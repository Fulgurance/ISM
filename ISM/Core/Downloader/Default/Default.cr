module ISM::Core::Downloader::Default

    Timeout = 30.seconds
    Redirects = 5
    Retry = 75
    Reject = 65
    Account = 65534_u32
    Block = 131072
    Invalid = "Invalid HTTPS response"
    Redirect = "Unsafe mirror redirect"
    Restricted = "Cannot restrict source downloader"
    Tag = /\A(?:W\/)?"[!#-~]{1,200}"\z/
    Scheme = "https"
end
