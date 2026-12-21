class ISM::Software::Configuration
    module Validator
        module Default
            Size = {"B" => 1_i64, "K" => 1024_i64, "M" => 1048576_i64, "G" => 1073741824_i64, "T" => 1099511627776_i64}
            Duration = {"ms" => 1_i64, "s" => 1000_i64, "m" => 60000_i64, "h" => 3600000_i64, "d" => 86400000_i64}
            Numeric = %w(integer decimal port duration size)
        end

        private def self.number(entry, value)
            case entry.kind
            when "size", "duration"
                match = /\A([0-9]+)([a-zA-Z]+)\z/.match(value) || Configuration.invalid
                factors = entry.kind == "size" ? Default::Size : Default::Duration

                unless entry.units.includes?(match[2])
                    Configuration.invalid
                end
                match[1].to_i64 * factors[match[2]]
            when "decimal"
                unless value.matches?(/\A[-+]?[0-9]+(?:\.[0-9]+)?\z/) && value.to_f64.finite?
                    Configuration.invalid
                end
                value.to_f64
            else
                unless value.matches?(/\A-?[0-9]+\z/)
                    Configuration.invalid
                end
                value.to_i64
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def self.constraints(entry)
            if {"duration", "size"}.includes?(entry.kind)
                factors = entry.kind == "size" ? Default::Size : Default::Duration

                if entry.units.empty? || !entry.units.all? { |unit| factors.has_key?(unit) }
                    Configuration.invalid
                end
            end
            unless entry.minimum || entry.maximum
                return
            end
            unless Default::Numeric.includes?(entry.kind)
                Configuration.invalid
            end
            low = entry.minimum.try { |v| number(entry, v) }
            high = entry.maximum.try { |v| number(entry, v) }

            if low && high && low > high
                Configuration.invalid
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def self.valid?(entry : Entry, value : String) : Bool
            if value.bytesize > 8192 || !value.valid_encoding? || Configuration::Default::Controls.matches?(value)
                return false
            end
            case entry.kind
            when "boolean", "enumeration", "flag"
                entry.values.includes?(value)
            when "integer", "decimal", "port", "duration", "size"
                n = number(entry, value)

                if entry.kind == "port" && !(1..65535).includes?(n)
                    return false
                end
                if entry.minimum.try { |low| n < number(entry, low) }
                    return false
                end
                if entry.maximum.try { |high| n > number(entry, high) }
                    return false
                end
                true
            when "relativepath"
                value == "." || value.split('/').all? { |component| !component.empty? && component != "." && component != ".." }
            when "path", "directory"
                value.starts_with?('/') && !value.split('/').includes?("..")
            when "address"
                Socket::IPAddress.valid?(value)
            when "hostname"
                value.size <= 253 && value.split('.').all? { |part| part.matches?(/\A[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?\z/) }
            when "list"
                (entry.separator == " " ? value.strip.split(/ +/) : value.split(entry.separator)).all? { |item| !item.strip.empty? && (entry.values.empty? || entry.values.includes?(item.strip)) }
            when "secret" then !value.empty?
            else true
            end
        rescue
            false
        end
    end
end
