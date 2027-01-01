# Compile-time input only. Store a digest in the program, never an executable.
require "digest/sha512"
require "json"

root = File.expand_path(path: "../../..", dir: __DIR__)
paths = Dir.cd(root) { Dir.glob("ISM/**/*.cr", "LibC/**/*.cr", "LibCrypto/**/*.cr", "Exception/**/*.cr", "CoreLibraries.cr").sort }
digest = Digest::SHA512.new

paths.each do |path|
    digest.update(path.to_json)
    File.open(filename: File.join(root, path)) { |input| digest.update(Digest::SHA512.new.update(input).final) }
end

puts digest.hexfinal.inspect
