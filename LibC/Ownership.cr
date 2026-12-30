lib LibC
    fun changeOwnerAt = fchownat(fd : Int, path : Char*, uid : UInt, gid : UInt, flags : Int) : Int
end
