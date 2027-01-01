module ISM::Core::Extraction::Default

  Block = 131072
  DecoderMemory = 256_u64 << 20
  AddressSpace = 2048_u64 << 20
  Directory = 0o040000_u32
  Regular = 0o100000_u32
  Symbolic = 0o120000_u32
  Type = 0o170000_u32
  Invalid = "Invalid source archive or extraction limits"
  Restriction = "Cannot isolate source extraction"
  MaximumThreads = 6
  Trailer = 16_i64 << 20
  HeaderAllowance = 65536_i64
  MaximumLinks = 40
  Mode = 0o755_u32
end
