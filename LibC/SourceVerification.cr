lib LibC
    fun openat(directory : Int, path : Char*, flags : Int, ...) : Int
end

lib LibC
    fun renameat(fromDir : Int, from : Char*, toDir : Int, to : Char*) : Int
    fun unlinkat(directory : Int, path : Char*, flags : Int) : Int
end
