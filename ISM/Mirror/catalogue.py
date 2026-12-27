"""Shared catalogue reader for ISM and the mirror tools. Python 3.11+."""
import concurrent.futures, fcntl, hashlib, json, os, re, shutil, ssl, subprocess
import sys, tempfile, time, urllib.request, urllib.parse, urllib.error, http.client
from pathlib import Path

NAME = r'[A-Za-z0-9_][A-Za-z0-9_+.~-]{0,220}'
HASH = r'[0-9a-f]{128}'
TTL = 90 * 86400
LIMIT = 16 << 20
OPENSSL = '/usr/bin/openssl'

def require(condition, reason):
    if not condition:
        raise ValueError(reason)

def digest(data):
    return hashlib.sha512(data).hexdigest()

def sha(path):
    with path.open('rb') as f:
        return hashlib.file_digest(f, 'sha512').hexdigest()

def atomic(path, data):
    with tempfile.NamedTemporaryFile(dir=path.parent, delete=False) as out:
        out.write(data)
        out.flush()
        os.fsync(out.fileno())
    os.replace(out.name, path)
    fd = os.open(path.parent, os.O_DIRECTORY)
    try:
        os.fsync(fd)
    finally:
        os.close(fd)

def verify(key, body, signature):
    require(len(signature) == 64, 'Invalid Ed25519 signature length')
    with tempfile.TemporaryDirectory() as d:
        p = Path(d)
        for name, data in [('key', key), ('content', body), ('signature', signature)]:
            (p/name).write_bytes(data)
        algorithm = subprocess.check_output([OPENSSL,'pkey','-pubin','-in',str(p/'key'),'-outform','DER'])
        require(len(algorithm)==44 and algorithm.startswith(bytes.fromhex('302a300506032b6570032100')), 'Expected Ed25519 key')
        result = subprocess.run([OPENSSL,'pkeyutl','-verify','-rawin','-pubin','-inkey',str(p/'key'),'-in',str(p/'content'),'-sigfile',str(p/'signature')],stdout=subprocess.DEVNULL)
        require(result.returncode == 0, 'Invalid mirror signature')

class SameOrigin(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl):
        new = urllib.parse.urlsplit(newurl)
        require(new.scheme == 'https' and new.netloc == urllib.parse.urlsplit(req.full_url).netloc, 'Unsafe mirror redirect')
        return super().redirect_request(req, fp, code, msg, headers, newurl)

def fetch(url, limit, out=None, optional=False):
    parsed = urllib.parse.urlsplit(url)
    require(parsed.scheme=='https' and parsed.hostname and parsed.username is None and not parsed.fragment, 'Expected HTTPS')
    client = urllib.request.build_opener(urllib.request.ProxyHandler({}), SameOrigin(), urllib.request.HTTPSHandler(context=ssl.create_default_context()))
    for attempt in range(3):
        try:
            with client.open(url, timeout=30) as response:
                require(response.status==200, 'Unexpected HTTP status')
                if out is None:
                    data = response.read(limit+1)
                    require(len(data)<=limit, 'Oversized mirror response')
                    return data
                out.seek(0)
                out.truncate()
                while chunk := response.read(262144):
                    require(out.tell()+len(chunk)<=limit,'Oversized archive')
                    out.write(chunk)
                if out.tell()!=limit:
                    raise IOError('Incomplete download')
                return
        except urllib.error.HTTPError as e:
            if optional and e.code==404:
                return None
            if e.code<500 or attempt==2:
                raise
        except (OSError, http.client.IncompleteRead):
            if attempt==2:
                raise
        time.sleep(2**attempt)

def parse(blob, kind):
    lines = iter(blob.decode('ascii').splitlines())
    def field(name,pattern):
        match = re.fullmatch(pattern,next(lines,''))
        require(match, 'Invalid catalogue field '+name)
        return match[1]
    def section(name, pattern):
        require(next(lines,'')==name,'Expected '+name)
        return field(name, '    ('+pattern+')')
    section('FORMATVERSION','1')
    generation, created, expires = [int(section(k,'[1-9][0-9]{0,18}')) for k in ('GENERATION','CREATED','EXPIRES')]
    require(0<expires-created<=TTL and created<=time.time()+300,'Invalid catalogue dates. Check the clock')
    link = section('ADDITIONSSHA512',HASH) if kind=='Sources' else ''
    require(next(lines,'')==kind.upper(),'Invalid catalogue')
    entries = {}
    for line in lines:
        require(line=='','Invalid record separator')
        name = field('file',f'    file: ({NAME})')
        owner = field('software',r'    software: (-|@[\w.+-]+:[\w.+-]+=[\w.+~-]+)')
        size = int(field('size',r'    size: ([1-9][0-9]{0,17})'))
        checksum = field('sha512',f'    sha512: ({HASH})')
        require(name not in entries and not name.endswith(('.sha512','.sig')) and name not in ('Sources.inf','Additions.inf'), 'Duplicate or reserved file '+name)
        require(owner!='-' or kind=='Additions','Source missing identity')
        entries[name]=(owner,size,checksum)
    return (generation,created,expires),link,entries

def read_pair(get, key, directory, freshness, pin=None):
    def read(section):
        body = get(section,'.inf')
        verify(key,body,get(section,'.sig'))
        return body,parse(body,section)
    first,(dates,link,sources)=read('Sources')
    second,(other,_,additions)=read('Additions')
    require(dates==other and digest(second)==link,'Mixed mirror generations')
    for name,record in additions.items():
        if name in sources:
            require(sources[name]==record,'Conflicting archive name '+name)
        if record[0]!='-':
            require(sources.get(name)==record,'Addition does not match source '+name)
    stamp = directory/'generation'
    identity = digest(first)
    if stamp.exists():
        old,checksum=stamp.read_text().split()
        require(dates[0]>int(old) or (dates[0]==int(old) and checksum==identity),'Mirror rollback or altered generation')
    if time.time()>=dates[2]:
        require(freshness=='Disabled','Expired catalogue. Renew signed mirror metadata')
        print('Warning: accepting an expired signed catalogue',file=sys.stderr)
    if pin is not None and not pin.exists():
        atomic(pin,key)
    atomic(stamp,f'{dates[0]} {identity}'.encode())
    return {'sources':sources,'additions':additions}

def transfer(base, directory, requests, records, key, policy):
    jobs={}
    results=[]
    for kind,name,owner in requests:
        require(name in records[kind], 'Missing mirror entry '+name)
        actual,size,checksum=records[kind][name]
        require(not owner or owner==actual, 'Incorrect source identity '+name)
        results.append([name,actual,checksum])
        jobs.setdefault(checksum,(kind,name,size))
    def valid(path,size,checksum):
        return path.is_file() and not path.is_symlink() and path.stat().st_size==size and sha(path)==checksum
    missing=[(k,*v) for k,v in jobs.items() if not valid(directory/k,v[2],k)]
    required=sum(x[3] for x in missing)
    require(shutil.disk_usage(directory).free>=required,f'Insufficient space for verified sources. Need {required} bytes')
    def download(job):
        checksum,kind,name,size=job
        with tempfile.TemporaryDirectory(dir=directory) as tmp:
            path=Path(tmp)/'partial'
            with path.open('wb') as f:
                fetch(base+kind+'/'+name,size,f)
                f.flush()
                os.fsync(f.fileno())
            require(valid(path,size,checksum),'Archive integrity failure '+name)
            os.replace(path,directory/checksum)
    def individual(job):
        kind,name,_=job
        url=base+kind+'/'+name
        optional=policy=='Automatic'
        body=fetch(url+'.sha512',129,optional=optional)
        sig=fetch(url+'.sig',64,optional=optional)
        if body is None and sig is None:
            print('Individual signature unavailable for '+name,file=sys.stderr)
            return False
        require(body==(records[kind][name][2]+'\n').encode() and sig is not None,'Inconsistent individual checksum '+name)
        verify(key,body,sig)
        return True
    with concurrent.futures.ThreadPoolExecutor(4) as pool:
        if policy!='Disabled':
            statuses=list(pool.map(individual,requests))
            for row,ok in zip(results,statuses):
                row.append('Enabled' if ok else 'Unavailable')
        else:
            for row in results:
                row.append('Disabled')
        list(pool.map(download,missing))
    return results

def prepare(config):
    host,url,freshness,policy,requests=config
    require(re.fullmatch(r'[A-Za-z0-9][A-Za-z0-9.-]*(?::[0-9]+)?',host),'Invalid mirror hostname')
    base='https://'+host+'/'
    require(freshness in ('Required','Disabled','Automatic') and policy in ('Required','Disabled','Automatic'),'Invalid mirror policy')
    root=Path('/var/cache/ism')
    state=Path('/var/lib/ism-catalogues')/digest(url.encode())
    cache=root/'sources'
    for path in (state,cache):
        for parent in [*reversed(path.parents),path]:
            parent.mkdir(mode=0o755,exist_ok=True)
            require(not parent.is_symlink() and parent.is_dir() and parent.stat().st_uid==0 and parent.stat().st_mode&0o022==0,'Unsafe directory '+str(parent))
    with (state/'lock').open('a') as lock:
        fcntl.flock(lock,fcntl.LOCK_EX)
        pin=state/'authority.pem'
        if not pin.exists():
            require(not (state/'generation').exists(),'Missing pinned mirror authority. Restore the accepted public key')
        else:
            require(not pin.is_symlink() and pin.is_file() and pin.stat().st_uid==0 and pin.stat().st_mode&0o022==0,'Unsafe signing key')
        key=pin.read_bytes() if pin.exists() else fetch(url,16384)
        def get(kind,ext):
            return fetch(base+kind.lower()+'/'+kind+ext,LIMIT if ext=='.inf' else 64)
        records=read_pair(get,key,state,freshness,pin)
        return transfer(base,cache,requests,records,key,policy)

if __name__=='__main__':
    try:
        print(json.dumps(prepare(json.load(sys.stdin))))
    except Exception as error:
        sys.exit('Source preparation failed: '+str(error))
