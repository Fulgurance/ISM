require "digest/sha512"
require "file_utils"
require "json"
require "openssl/hmac"
require "random/secure"
require "./Exception/Exception"
require "./ISM/Error/Error"
require "./ISM/Core/Embedded/Default/Default"
require "./ISM/Compilation/Default/Default"
require "./ISM/Compilation/Compilation"

ISM::Compilation.build
