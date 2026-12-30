module ISM

    class CommandLine

        class CatalogueIndex

            alias D = CatalogueData::Default

            getter data : CatalogueData
            getter directory : String
            @inputs = Digest::SHA512.new

            def initialize(root : String, writable : Bool)
                @directory = File.join(root, Path::SoftwaresDirectory)
                @data = CatalogueData.new(root: root, writable: writable)
            end

            def includeFile(path : String)
                digest = Digest::SHA512.hexdigest(PatchInformation.readRegular(path: path))

                @inputs.update(Digest::SHA512.digest(path.lchop(@directory)))
                @inputs.update(digest)
                digest
            rescue failure
                ISM::Error.propagate(failure)
            end

            def stamp(port : String, name : String, version : String, history : String)
                folder = File.join(@directory, port, name, version)
                path = File.join(folder, ISM::Filename::Information)
                installer = File.join(folder, ISM::Filename::Installer)
                code = D::Missing

                if File.info?(installer, follow_symlinks: false)
                    code = includeFile(path: installer)
                end

                content = PatchInformation.readRegular(path: path)
                stamp = Digest::SHA512.hexdigest({port, name, version, history, code, Digest::SHA512.hexdigest(content)}.to_json)

                @inputs.update(stamp)
                @data.track(stamp: stamp, content: content)
                stamp
            rescue failure
                ISM::Error.propagate(failure)
            end

            def finish
                generation = @inputs.hexfinal

                @data.publish(generation: generation)
                generation
            rescue failure
                ISM::Error.propagate(failure)
            end
        end
    end
end
