module ISM
    class KernelOptionCatalog
        module Default

            RecursiveKconfigSourceText = "Recursive Kconfig source: %s"
            UnmatchedInText = "Unmatched %s in %s"

            KconfigKeywords = { :config => "config",
                                :menuconfig => "menuconfig",
                                :bool => "bool",
                                :tristate => "tristate",
                                :defBool => "def_bool",
                                :defTristate => "def_tristate",
                                :string => "string",
                                :hex => "hex",
                                :int => "int",
                                :dependsOn => "depends on",
                                :if => "if",
                                :endif => "endif",
                                :menu => "menu",
                                :endmenu => "endmenu",
                                :choice => "choice",
                                :endchoice => "endchoice",
                                :comment => "comment",
                                :mainmenu => "mainmenu",
                                :source => "source",
                                :prompt => "prompt",
                                :default => "default",
                                :transitional => "transitional",
                                :help => "help"}

        end
    end
end
