lib LibC
    fun ismUnshare = unshare(flags : Int32) : Int32
    fun ismSetns = setns(fd : Int32, flags : Int32) : Int32
end
