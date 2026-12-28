module ISM
    module Option
        class Tools
            module Default

                ShortText = "-t"
                LongText = "tools"
                Description = "Development tools for ISM."
                Usage = "#{CommandLine::Default::Name} tools"
                Examples = Array(String){"#{CommandLine::Default::Name} tools"}
                Options = Array(CommandLine::Option){Tools::CompileDependencyGraphs.new, Tools::DetectCompilationPolicy.new, Tools::TestCompilationPolicy.new, Tools::ShowCompilationPolicyHistory.new, Tools::GenerateCompilationPolicy.new}

            end
        end
    end
end
