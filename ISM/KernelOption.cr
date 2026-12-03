module ISM

    class KernelOption

        module Default

            FileLoadProcessSyntaxErrorText1 = "Syntax error while loading "
            FileLoadProcessSyntaxErrorText2 = " at line "

        end

        include JSON::Serializable

        property name : String
        property description : String
        property tristate : Bool
        property dependencyExpression : String = ""

        def initialize( @name = String.new,
                        @description = String.new,
                        @tristate = false,
                        @dependencyExpression = "")
        end

        def self.loadConfiguration(path : String)
            begin
                return from_json(File.read(path))
            rescue error : JSON::ParseException
                puts    "#{Default::FileLoadProcessSyntaxErrorText1 +
                        path +
                        Default::FileLoadProcessSyntaxErrorText2 +
                        error.line_number.to_s}".colorize(ISM::Core::Colour::Default::Yellow)
                return self.new
            end

            rescue exception
                    ISM::Error.show(className: "ISM::KernelOption",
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

            file = File.open(path,"w")
            to_json(file)
            file.close

            rescue exception
                    ISM::Error.show(className: "ISM::KernelOption",
                                    functionName: "writeConfiguration",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
        end

    end

end
