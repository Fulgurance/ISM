module ISM::Core::FileWorker
end

lib ISM::Core::FileWorker::Runtime
  fun read = read(fd : Int32, b : Void*, n : Int64) : Int64
  fun write = write(fd : Int32, b : Void*, n : Int64) : Int64
  fun quit = _exit(code : Int32) : NoReturn
  fun close_range(first : UInt32, last : UInt32, flags : Int32) : Int32
  fun ctl = prctl(c : Int32, a : Int64, b : Void*, d : Int64, e : Int64) : Int32
  struct Program
    len : UInt16
    ins : Void*
  end
end
# Linux x86_64 classic BPF. Check the architecture before matching read, write and exit.
filter = {
    0x400000020_u64, 0xc000003e00010015_u64, 0x8000000000000006_u64,
    0x20_u64,
    0x1000015_u64, 0x7fff000000000006_u64,
    0x101000015_u64, 0x7fff000000000006_u64,
    0xe701000015_u64, 0x7fff000000000006_u64,
    0x3c01000015_u64, 0x7fff000000000006_u64,
    0x8000000000000006_u64,
}
buf = uninitialized StaticArray(UInt8, 16384)
p = ISM::Core::FileWorker::Runtime::Program.new
p.len = 13_u16
p.ins = pointerof(filter).as(Void*)
b = pointerof(buf).as(Void*)

if ISM::Core::FileWorker::Runtime.close_range(2_u32, 0xffffffff_u32, 0) != 0
    ISM::Core::FileWorker::Runtime.quit(1)
end

if ISM::Core::FileWorker::Runtime.ctl(38, 1_i64, Pointer(Void).new(0_u64), 0_i64, 0_i64) != 0 || ISM::Core::FileWorker::Runtime.ctl(22, 2_i64, pointerof(p).as(Void*), 0_i64, 0_i64) != 0
    ISM::Core::FileWorker::Runtime.quit(2)
end

while true
    n = ISM::Core::FileWorker::Runtime.read(0, b, 16384_i64)

    if n == 0_i64
        ISM::Core::FileWorker::Runtime.quit(0)
    end

    if n < 0_i64 || ISM::Core::FileWorker::Runtime.write(1, b, n) != n
        ISM::Core::FileWorker::Runtime.quit(3)
    end
end
