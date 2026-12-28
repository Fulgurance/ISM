module ISM
    module Option
        class Tools
            class CompileDependencyGraphs
                module Default
                    Heading = "Dependency graph"
                    Output = "Output"
                    Size = "Size"
                    Versions = "Versions"
                    Branches = "Branches"
                    Bytes = "%d bytes"
                    Saved = "Dependency graph saved"

                    ShortText = "-cd"
                    LongText = "compiledependencygraphs"
                    Description = "Generate an optional dependency graph for a software version or local recipe directory. The optional output is an existing directory or a file path. By default, use the current directory for a name or the recipe directory for a local path."
                    Usage = "#{CommandLine::Default::Name} tools compiledependencygraphs [software or directory] [optional output]"
                    Examples = Array(String){
                        "#{CommandLine::Default::Name} tools compiledependencygraphs Gcc",
                        "#{CommandLine::Default::Name} tools compiledependencygraphs @ProgrammingTools-Main:Gcc-15.2.0 /tmp",
                        "#{CommandLine::Default::Name} tools compiledependencygraphs ./Gcc/15.2.0 ./DependencyGraph.inf"
                    }
                    Generating = "Generating precompiled dependencies for %s"
                    Complete = "Precompiled dependencies generated successfully"
                    Summary = "File: %s (%d bytes)\n    Software versions analysed: %d\n    Dependency branches generated: %d"
                    Failure = "Cannot generate precompiled dependencies. %s"
                    Missing = "Expected a local software directory containing Information.inf."

                end
            end
        end
    end
end
