module ISM
    module Core
        class Data
            module Exportable
                module ClassMethods
                    def readData(path : String)
                        return fromData(File.read(path), path)
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end

                    def fromData(content : String, source : String)
                        return fromData(Data.parse(content: content, source: source))
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end

                    def fromData(document : Data)
                        object = new
                        object.loadData(document)
                        return object
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end

                end
            end
        end
    end
end
