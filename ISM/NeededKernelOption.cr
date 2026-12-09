module ISM

    class NeededKernelOption

        module Default

            FileLoadProcessSyntaxErrorText1 = "Syntax error while loading "
            FileLoadProcessSyntaxErrorText2 = " at line "

        end

        include ISM::Core::Data::Exportable

        getter name : String
        getter state : String
        getter value : String


        def initialize( @name = String.new,
                        @state = String.new,
                        @value = String.new)
        end

        def self.loadConfiguration(path : String)
            begin
                return readData(path)
            rescue error : Core::Data::ParseError
                puts error.message.to_s.colorize(ISM::Core::Colour::Default::Yellow)
                return self.new
            end

            rescue exception
                ISM::Error.show(className: "ISM::NeededKernelOption",
                                functionName: "loadConfiguration",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def writeConfiguration(path : String)
            finalPath = path.chomp(path[path.rindex("/")..-1])

            if !Dir.exists?(finalPath)
                Dir.mkdir_p(finalPath)
            end

            Core::OperationGuard.publishConfiguration(path: path, configuration: self)

            rescue exception
                ISM::Error.show(className: "ISM::NeededKernelOption",
                                functionName: "writeConfiguration",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

    end

end
