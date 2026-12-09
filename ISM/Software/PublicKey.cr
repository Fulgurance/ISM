module ISM

    class Software

        class PublicKey

            include ISM::Core::Data::Exportable

            getter author : String
            getter email : String
            getter url : String

            getter comment : String? = nil

            def_equals_and_hash @author, @email, @url, @comment

            def initialize( @author = String.new,
                            @email = String.new,
                            @url = String.new,
                            @comment = nil)
            end

            def self.loadConfiguration(path = String.new)
                return readData(path)

                rescue exception
                ISM::Error.show(className: "ISM::Software::PublicKey",
                                functionName: "loadConfiguration",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
            end

        end

    end

end
