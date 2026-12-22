module ISM

    module TraceLog

        def self.record(accessor : String,
                        function : String,
                        message : String)
            logDirectoryPath = "#{Ism.settings.rootPath}#{Path::LogsDirectory}"

            if !Dir.exists?(logDirectoryPath)
                Ism.createSystemDirectory(path: logDirectoryPath)
            end

            recordingTime = Time.local

            day = recordingTime.day
            month = recordingTime.month
            year = recordingTime.year
            hour = recordingTime.hour
            minute = recordingTime.minute
            second = recordingTime.second

            date = "------------------(#{day}/#{month}/#{year} #{hour}:#{minute}:#{second})------------------"

            record = "\n#{date}\n#{accessor}::#{function}:\n#{message}\n"

            File.write("#{logDirectoryPath}#{Filename::TraceLog}", record, mode: "a")

            rescue exception
                ISM::Error.report(exception)
        end

    end

end
