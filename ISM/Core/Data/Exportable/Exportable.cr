module ISM
    module Core
        class Data
            # Makes instance variables available to the typed reader and writer.
            module Exportable

                macro included
                    extend ISM::Core::Data::Exportable::ClassMethods
                end

                # Loads directly into instance variables, including read-only fields.
                protected def loadData(document : Data)
                    {% for field in @type.instance_vars %}
                        {% unless field.annotation(Data::Ignore) %}
                            entry = document.section(name: {{@type.annotation(Data::JoinedFields) ? field.name.stringify.upcase : field.name.underscore.upcase.stringify}})

                            if entry
                                @{{field.name}} = document.decode(entry, {{field.type}})
                            end
                        {% end %}
                    {% end %}
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                def writeData(io : IO, depth : Int32 = 0)
                    {% for field in @type.instance_vars %}
                        {% unless field.annotation(Data::Ignore) %}
                            Data.writeField(io, {{@type.annotation(Data::JoinedFields) ? field.name.stringify.upcase : field.name.underscore.upcase.stringify}}, @{{field.name}}, depth)
                        {% end %}
                    {% end %}
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                def toData : String
                    return String.build do |io|
                        writeData(io)
                    end
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

            end
        end
    end
end
