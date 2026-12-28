// Linux x86-64. Never install setuid. Only the trusted task starts this process.
// Keep the build behind Bubblewrap's barrier until the collector is ready.
#define _GNU_SOURCE
#include <dlfcn.h>
#include <errno.h>
#include <fcntl.h>
#include <grp.h>
#include <linux/bpf.h>
#include <linux/perf_event.h>

#include <signal.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <sys/prctl.h>
#include <sys/stat.h>
#include <sys/syscall.h>
#include <sys/wait.h>
#include <unistd.h>
#ifndef __x86_64__
#error Unsupported measurement ABI
#endif

enum { Calls=512, Errors=512, Flags=1024, Width=65, Active=1284, Invalid, Size };
static const int selected[]={SYS_mmap,SYS_mprotect,SYS_socket,SYS_socketpair};
static uint64_t totals[Size];
static char directory[128];
static int lifeline=-1;
static int group=-1, child=-1, tracer=-1, map=-1, arguments_map=-1;
static int (*lookup)(int,const void*,void*);

static int put(const char *name,const char *text) {
    int fd=openat(group,name,O_WRONLY|O_CLOEXEC);
    if(fd<0) return -1;
    int result=write(fd,text,strlen(text))==(ssize_t)strlen(text)?0:-1;
    close(fd);
    return result;
}
static void cleanup(void) {
    if(lifeline>=0) close(lifeline);
    if(group>=0) put("cgroup.kill","1");
    if(child>0) kill(child,SIGKILL);
    if(tracer>0) kill(tracer,SIGKILL);
    while(wait(NULL)>0 || errno==EINTR) {}
    if(group>=0) close(group);
    if(directory[0]) {
        for(int i=0;i<100 && rmdir(directory)<0 && errno==EBUSY;i++) usleep(1000);
    }
}
// The guard owns only the cleanup descriptor and the read side of the
// lifeline. Unexpected monitor death must also stop detached grandchildren.
static int protect_group(void) {
    int pipefd[2];
    if(pipe2(pipefd,O_CLOEXEC)) return -1;
    int guard=fork();
    if(!guard) {
        int a=fcntl(group,F_DUPFD_CLOEXEC,5),b=fcntl(pipefd[0],F_DUPFD_CLOEXEC,5);
        if(a<0 || b<0 || dup2(a,3)<0 || dup2(b,4)<0 || close_range(5,~0U,0)) _exit(1);
        group=3;
        char byte;
        while(read(4,&byte,1)<0 && errno==EINTR) {}
        put("cgroup.kill","1");
        for(int i=0;i<500 && rmdir(directory)<0 && errno==EBUSY;i++) usleep(2000);
        _exit(0);
    }
    close(pipefd[0]);
    lifeline=pipefd[1];
    return guard;
}
static void fail(const char *reason) {
    fprintf(stderr,"ISM could not complete compilation measurement. Check the host collector and cgroup permissions. [ %s ]\n",reason);
    exit(125);
}
#define CHECK(test) do { if(!(test)) fail(#test); } while(0)

// Bounded counters only. No pointers, buffers or command arguments leave the kernel.
static struct bpf_insn code[256];
static int n;
#define I(c,d,s,o,v) code[n++]=(struct bpf_insn){c,d,s,o,v}
static void get_counter(void) {
    I(BPF_STX|BPF_W|BPF_MEM,10,7,-4,0);
    I(BPF_LD|BPF_DW|BPF_IMM,1,BPF_PSEUDO_MAP_FD,0,map);
    I(0,0,0,0,0);
    I(BPF_ALU64|BPF_MOV|BPF_X,2,10,0,0);
    I(BPF_ALU64|BPF_ADD|BPF_K,2,0,0,-4);
    I(BPF_JMP|BPF_CALL,0,0,0,BPF_FUNC_map_lookup_elem);
}
static void counter(void) {
    get_counter();
    I(BPF_JMP|BPF_JEQ|BPF_K,0,0,2,0);
    I(BPF_ALU64|BPF_MOV|BPF_K,1,0,0,1);
    I(BPF_STX|BPF_DW|BPF_XADD,0,1,0,0);
}
// Match entry to return by thread. Keep only a bounded numeric bucket.
static void argument_key(void) {
    I(BPF_JMP|BPF_CALL,0,0,0,BPF_FUNC_get_current_pid_tgid);
    I(BPF_STX|BPF_DW|BPF_MEM,10,0,-16,0);
    I(BPF_LD|BPF_DW|BPF_IMM,1,BPF_PSEUDO_MAP_FD,0,arguments_map);
    I(0,0,0,0,0);
    I(BPF_ALU64|BPF_MOV|BPF_X,2,10,0,0);
    I(BPF_ALU64|BPF_ADD|BPF_K,2,0,0,-16);
}
static void argument_event(int exits) {
    argument_key();
    if(!exits) {
        I(BPF_STX|BPF_W|BPF_MEM,10,7,-20,0);
        I(BPF_ALU64|BPF_MOV|BPF_X,3,10,0,0);
        I(BPF_ALU64|BPF_ADD|BPF_K,3,0,0,-20);
        I(BPF_ALU64|BPF_MOV|BPF_K,4,0,0,BPF_ANY);
        I(BPF_JMP|BPF_CALL,0,0,0,BPF_FUNC_map_update_elem);
    } else {
        I(BPF_JMP|BPF_CALL,0,0,0,BPF_FUNC_map_lookup_elem);
        int missing=n;
        I(BPF_JMP|BPF_JEQ|BPF_K,0,0,0,0);
        I(BPF_LDX|BPF_W|BPF_MEM,7,0,0,0);
        I(BPF_LDX|BPF_DW|BPF_MEM,1,6,16,0);
        int failed=n;
        I(BPF_JMP|BPF_JSLT|BPF_K,1,0,0,0);
        counter();
        code[failed].off=n-failed-1;
        argument_key();
        I(BPF_JMP|BPF_CALL,0,0,0,BPF_FUNC_map_delete_elem);
        code[missing].off=n-missing-1;
    }
    int ok=n;
    I(BPF_JMP|BPF_JEQ|BPF_K,0,0,0,0);
    I(BPF_ALU64|BPF_MOV|BPF_K,7,0,0,Invalid);
    counter();
    code[ok].off=n-ok-1;
}
static void attach(void *lib,uint64_t id,int exits) {
    int (*load)(int,const char*,const char*,const struct bpf_insn*,size_t,const void*)=dlsym(lib,"bpf_prog_load");
    CHECK(load);
    n=0;
    I(BPF_ALU64|BPF_MOV|BPF_X,6,1,0,0);
    I(BPF_JMP|BPF_CALL,0,0,0,BPF_FUNC_get_current_cgroup_id);
    I(BPF_LD|BPF_DW|BPF_IMM,1,0,0,id);
    I(0,0,0,0,id>>32);
    int gate=n;
    I(BPF_JMP|BPF_JNE|BPF_X,0,1,0,0);
    I(BPF_LDX|BPF_DW|BPF_MEM,7,6,8,0);
    // Exclude the launcher up to the first command exec.
    if(!exits) {
        int skip=n;
        I(BPF_JMP|BPF_JNE|BPF_K,7,0,0,SYS_execve);
        I(BPF_ALU64|BPF_MOV|BPF_K,7,0,0,Active);
        counter();
        I(BPF_ALU64|BPF_MOV|BPF_K,7,0,0,SYS_execve);
        code[skip].off=n-skip-1;
    }
    I(BPF_ALU64|BPF_MOV|BPF_X,8,7,0,0);
    I(BPF_ALU64|BPF_MOV|BPF_K,7,0,0,Active);
    get_counter();
    int missing=n;
    I(BPF_JMP|BPF_JEQ|BPF_K,0,0,0,0);
    I(BPF_LDX|BPF_DW|BPF_MEM,1,0,0,0);
    int inactive=n;
    I(BPF_JMP|BPF_JEQ|BPF_K,1,0,0,0);
    I(BPF_ALU64|BPF_MOV|BPF_X,7,8,0,0);
    // rt_sigreturn can restore a frame without an originating syscall.
    int no_origin=n;
    if(exits) I(BPF_JMP|BPF_JEQ|BPF_K,7,0,0,-1);
    int good=n;
    I(BPF_JMP|BPF_JLT|BPF_K,7,0,0,Calls);
    I(BPF_ALU64|BPF_MOV|BPF_K,7,0,0,Invalid);
    counter();
    int invalid=n;
    I(BPF_JMP|BPF_JA,0,0,0,0);
    code[good].off=n-good-1;
    int success=-1;
    if(exits) {
        I(BPF_LDX|BPF_DW|BPF_MEM,1,6,16,0);
        success=n;
        I(BPF_JMP|BPF_JSGE|BPF_K,1,0,0,0);
        I(BPF_ALU64|BPF_ADD|BPF_K,7,0,0,Errors);
    }
    counter();
    if(exits) {
        code[success].off=n-success-1;
        for(int j=0;j<4;j++) I(BPF_JMP|BPF_JEQ|BPF_K,8,0,4-j,selected[j]);
        int skip=n;
        I(BPF_JMP|BPF_JA,0,0,0,0);
        argument_event(1);
        code[skip].off=n-skip-1;
    } else for(int j=0;j<4;j++) {
        int skip=n;
        I(BPF_JMP|BPF_JNE|BPF_K,8,0,0,selected[j]);
        I(BPF_LDX|BPF_DW|BPF_MEM,7,6,j<2?32:16,0);
        I(BPF_JMP|BPF_JLT|BPF_K,7,0,1,64);
        I(BPF_ALU64|BPF_MOV|BPF_K,7,0,0,64);
        I(BPF_ALU64|BPF_ADD|BPF_K,7,0,0,Flags+j*Width);
        argument_event(0);
        code[skip].off=n-skip-1;
    }
    if(exits) code[no_origin].off=n-no_origin-1;
    code[gate].off=n-gate-1;
    code[missing].off=n-missing-1;
    code[inactive].off=n-inactive-1;
    code[invalid].off=n-invalid-1;

    I(BPF_ALU64|BPF_MOV|BPF_K,0,0,0,0);
    I(BPF_JMP|BPF_EXIT,0,0,0,0);
    int prog=load(BPF_PROG_TYPE_TRACEPOINT,"ism_counts","GPL",code,n,NULL);
    if(prog<0 && (errno==ENOSYS || errno==EOPNOTSUPP)) exit(126);
    CHECK(prog>=0);
    FILE *f=fopen(exits?"/sys/kernel/tracing/events/raw_syscalls/sys_exit/id":
                         "/sys/kernel/tracing/events/raw_syscalls/sys_enter/id","r");
    int event;
    if(!f && errno==ENOENT) exit(126);
    CHECK(f && fscanf(f,"%d",&event)==1);
    fclose(f);
    struct perf_event_attr a={.size=sizeof(a),.type=PERF_TYPE_TRACEPOINT,.config=event,.sample_period=1,.disabled=1};
    // Tracepoint attachment is global. A second attachment of the same program returns EEXIST.
    { int i=0;
        int fd=syscall(SYS_perf_event_open,&a,-1,i,-1,PERF_FLAG_FD_CLOEXEC);
        CHECK(fd>=0 && !ioctl(fd,PERF_EVENT_IOC_SET_BPF,prog) && !ioctl(fd,PERF_EVENT_IOC_ENABLE,0));
    }
}
static void bpf(void) {
    void *lib=dlopen("libbpf.so.1",RTLD_NOW|RTLD_LOCAL);
    if (!lib) {
        // The collector failed to load. Do not classify an unknown loader error as missing support.
        fail("libbpf");
    }
    int (*create)(int,const char*,unsigned,unsigned,unsigned,const void*)=dlsym(lib,"bpf_map_create");
    lookup=dlsym(lib,"bpf_map_lookup_elem");
    CHECK(create && lookup);
    map=create(BPF_MAP_TYPE_ARRAY,"ism_counts",4,8,Size,NULL);
    arguments_map=create(BPF_MAP_TYPE_HASH,"ism_arguments",8,4,4096,NULL);
    if(arguments_map<0 && (errno==ENOSYS || errno==EOPNOTSUPP)) exit(126);
    CHECK(arguments_map>=0);
    struct stat st;
    CHECK(map>=0 && !fstat(group,&st));
    attach(lib,st.st_ino,0);
    attach(lib,st.st_ino,1);
}

// Consume numeric output in memory. Track split lines per thread.
static void consume(FILE *input) {
    static struct {int pid,call,bucket;} pending[4096];
    char line[4096];
    while(fgets(line,sizeof line,input)) {
        int pid, call, pos=0, bucket=0;
        CHECK(strchr(line,'\n'));
        if(strstr(line,"--- ") || strstr(line,"+++ ")) continue;
        CHECK(sscanf(line,"%d [%d] %n",&pid,&call,&pos)==2 && pos>0 && pid>0);
        char *row=line+pos;
        if(!totals[Active] && call!=SYS_execve) continue;
        CHECK(call>=0 && call<Calls);
        int i=0;
        if(!strncmp(row,"<...",4)) {
            while(i<4096 && pending[i].pid!=pid) i++;
            CHECK(i<4096 && pending[i].call==call);
            bucket=pending[i].bucket;
            pending[i].pid=0;
        } else {
            if(call==SYS_execve) totals[Active]++;
            totals[call]++;
            for(int j=0;j<4;j++) if(call==selected[j]) {
                char *v=strchr(row,'(');
                CHECK(v);
                if(j<2) {
                    v=strchr(v,',');
                    CHECK(v);
                    v=strchr(v+1,',');
                    CHECK(v);
                }
                char *end;
                unsigned long value=strtoul(v+1,&end,0);
                CHECK(end>v+1 && (*end==',' || *end==')' || *end==' '));
                bucket=Flags+j*Width+(value<64?value:64);
            }
            if(strstr(row,"<unfinished ...>")) {
                while(i<4096 && pending[i].pid) i++;
                CHECK(i<4096);
                pending[i].pid=pid;
                pending[i].call=call;
                pending[i].bucket=bucket;
                continue;
            }
        }
        char *result=strstr(row,"= ");
        CHECK(result);
        if(result[2]=='-' || (result[2]=='?' && result[3]==' ')) totals[Errors+call]++;
        else if(bucket) totals[bucket]++;
    }
    CHECK(feof(input));
    for(int i=0;i<4096;i++) CHECK(!pending[i].pid);
}
static FILE *trace(int pid) {
    int pipefd[2];
    CHECK(!pipe(pipefd));
    tracer=fork();
    CHECK(tracer>=0);
    if(!tracer) {
        char target[32];
        snprintf(target,sizeof target,"%d",pid);
        if(prctl(PR_SET_PDEATHSIG,SIGKILL) || dup2(pipefd[1],3)<0 || close_range(4,~0U,0)) _exit(125);
        execl("/usr/bin/strace","strace","-n","-f","-qq","-e","raw=all","-o","/proc/self/fd/3","-p",target,NULL);
        _exit(125);
    }
    close(pipefd[1]);
    char path[64],line[256];
    snprintf(path,sizeof path,"/proc/%d/status",pid);
    for(int i=0;i<5000;i++) {
        FILE *status=fopen(path,"r");
        CHECK(status);
        int attached=0;
        while(fgets(line,sizeof line,status) && sscanf(line,"TracerPid: %d",&attached)!=1) {}
        fclose(status);
        if(attached==tracer) return fdopen(pipefd[0],"r");
        CHECK(!waitpid(tracer,NULL,WNOHANG));
        usleep(1000);
    }
    fail("strace attach");
    return NULL;
}
int main(int argc,char **argv) {
    // No elevated execution through an unprivileged installation of this binary.
    CHECK(argc>=6 && !getuid() && !geteuid());
    int manager=getppid();
    CHECK(manager>=1 && !prctl(PR_SET_PDEATHSIG,SIGKILL) && getppid()==manager);
    int use_bpf=!strcmp(argv[1],"ebpf");
    CHECK(use_bpf || !strcmp(argv[1],"strace"));
    int uid=atoi(argv[2]),gid=atoi(argv[3]),out=atoi(argv[4]);
    CHECK(uid>0 && gid>0 && out>2);
    CHECK(!strcmp(argv[5],"/usr/bin/bwrap") || !strcmp(argv[5],"/usr/bin/prlimit"));
    char path[128];
    snprintf(path,sizeof path,"/sys/fs/cgroup/ism-%d",getpid());
    CHECK(!mkdir(path,0700));
    strcpy(directory,path);
    atexit(cleanup);
    group=open(path,O_DIRECTORY|O_CLOEXEC|O_NOFOLLOW);
    CHECK(group>=0 && !faccessat(group,"cgroup.kill",W_OK,0));
    int info[2],barrier[2];
    CHECK(!pipe(info) && !pipe(barrier));
    char a[32],b[32];
    snprintf(a,sizeof a,"%d",info[1]);
    snprintf(b,sizeof b,"%d",barrier[0]);
    char **args=calloc(argc+5,sizeof(char*));
    CHECK(args);
    int index=0;
    for(int i=5;i<argc;i++) {
        args[index++]=argv[i];
        if(!strcmp(argv[i],"/usr/bin/bwrap")) {
            args[index++]="--info-fd"; args[index++]=a;
            args[index++]="--block-fd"; args[index++]=b;
            while(++i<argc) args[index++]=argv[i];
        }
    }
    int parent=getpid();
    child=fork();
    CHECK(child>=0);
    if(!child) {
        close(info[0]); close(barrier[1]); close(out);
        if(setgroups(0,NULL) || setgid(gid) || setuid(uid) ||
           prctl(PR_SET_NO_NEW_PRIVS,1,0,0,0) || prctl(PR_SET_PDEATHSIG,SIGKILL) || getppid()!=parent) _exit(125);
        execv(args[0],args);
        _exit(125);
    }
    close(info[1]); close(barrier[0]);
    char json[4096]={0},number[32];
    int pid=0;
    CHECK(read(info[0],json,sizeof json-1)>0);
    char *field=strstr(json,"\"child-pid\"");
    CHECK(field && sscanf(field,"\"child-pid\" : %d",&pid)==1 && pid>1);
    // Confirm Bubblewrap still owns the blocked child before moving it.
    char status_path[64],line[256];
    snprintf(status_path,sizeof status_path,"/proc/%d/status",pid);
    FILE *proc=fopen(status_path,"r");
    CHECK(proc);
    int owner=0;
    while(fgets(line,sizeof line,proc) && sscanf(line,"PPid: %d",&owner)!=1) {}
    fclose(proc);
    CHECK(owner==child);
    snprintf(number,sizeof number,"%d",pid);
    CHECK(!put("cgroup.procs",number));
    FILE *stream=NULL;
    if(use_bpf) bpf();
    else { stream=trace(pid); CHECK(stream); }
    int guard=protect_group();
    CHECK(guard>0);
    CHECK(write(barrier[1],"1",1)==1);
    close(barrier[1]);
    int status;
    if(stream) {
        consume(stream);
        fclose(stream);
        CHECK(waitpid(tracer,&status,0)==tracer);
        tracer=-1;
        CHECK(status==0);
    }
    CHECK(waitpid(child,&status,0)==child);
    child=-1;
    if(status) return WIFEXITED(status)?WEXITSTATUS(status):128+WTERMSIG(status);
    int procs=openat(group,"cgroup.procs",O_RDONLY);
    CHECK(procs>=0 && read(procs,number,1)==0);
    if(use_bpf) for(int i=0;i<Size;i++) CHECK(!lookup(map,&i,&totals[i]));
    CHECK(totals[SYS_execve]);
    CHECK(!totals[Invalid]);
    CHECK(totals[SYS_exit_group] || totals[SYS_exit]);
    // A seccomp errno response can reach sys_exit without a sys_enter event.
    // Keep these unsuccessful attempts out of candidate grants.
    if(use_bpf && totals[SYS_clone3]==0) totals[SYS_clone3]=totals[Errors+SYS_clone3];
    for(int i=0;i<Calls;i++) {
        if(totals[i]<totals[Errors+i]) {
            fprintf(stderr,"Inconsistent counts for syscall %d\n",i);
            fail("counter validation");
        }
    }
    CHECK(waitpid(guard,NULL,WNOHANG)==0);
    CHECK(write(out,totals,sizeof totals)==sizeof totals);
    return 0;
}
