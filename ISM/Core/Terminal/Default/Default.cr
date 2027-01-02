module ISM
    module Core
        module Terminal
            module Default

                GuardTimeout = 5000
                HideCursor = "\e[?25l"
                ShowCursor = "\e[?25h"
                UnsafeInput = "Cannot protect terminal input. Use the foreground terminal."
                CancelInput = "Confidential input cancelled"
                BadInput = "Invalid or oversized confidential input"
                SecretLimit = 512
                ConfigLimit = 8192
                Requests = [0x5401_u64, 0x5404_u64, 0x540f_u64, 0x5429_u64, 0x802c542a_u64, 0x402c542d_u64]
                GuardFilter = "ism-terminal"
                Channel = 0x80001
                ConfirmUnlocked = "Use unlocked memory for this secret despite the risk of swapping?"
                Name = ENV.fetch("TERM", "").downcase
                ColourMode = ENV.fetch("COLORTERM", "").downcase
                Console = Name == "linux" || Name.starts_with?("linux-")
                Limited = {"", "dumb", "unknown", "cons25", "emacs"}.includes?(Name)
                Interactive = STDOUT.tty?
                Animated = Interactive && !Limited
                TrueColour = !Console && !Limited && ({"truecolor", "24bit"}.includes?(ColourMode) ||
                    Name.ends_with?("-direct") || Name.includes?("truecolor") || ENV.has_key?("KONSOLE_VERSION"))
                Indexed = !Console && !TrueColour && Name.includes?("256color")
                TitleTerminals = {"xterm", "rxvt", "konsole", "screen", "tmux", "alacritty", "kitty", "foot", "wezterm"}
                Locale = {"LC_ALL", "LC_CTYPE", "LANG"}.map { |name| ENV.fetch(name, "") }.find { |value| !value.empty? } || "C"
                Unicode = Locale.downcase.delete('-').includes?("utf8")
                Ellipsis = Unicode && !Limited && !Console ? "…" : "."

                Marker = Unicode && !Limited && !Console ? "■" : "*"

                Columns = 80
                Rows = 24
                {% if flag?(:powerpc64) || flag?(:ppc64) || flag?(:ppc64le) %}
                    SizeRequest = 0x40087468_u64
                {% else %}
                    SizeRequest = 0x5413_u64
                {% end %}
                # Linux LC_CTYPE_MASK. Keep one immutable locale for the process lifetime.
                CharacterLocale = LibC.terminalLocale(1, "C.UTF-8", Pointer(Void).null)

            end
        end
    end
end
