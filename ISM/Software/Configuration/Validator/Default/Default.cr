class ISM::Software::Configuration
    module Validator
        module Default
            Size = {"B" => 1_i64, "K" => 1024_i64, "M" => 1048576_i64, "G" => 1073741824_i64, "T" => 1099511627776_i64}
            Duration = {"ms" => 1_i64, "s" => 1000_i64, "m" => 60000_i64, "h" => 3600000_i64, "d" => 86400000_i64}
            Numeric = %w(integer decimal port duration size)
        end
    end
end
