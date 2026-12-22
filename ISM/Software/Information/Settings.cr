module ISM
    class Software
        class Information

            # Component selections have their own file. A blacklist never configures a component.
            def saveSelection(optionName : String? = nil)
                path = settingsFilePath
                settings = Settings.load(path: path)
                settings.record(software: self, optionName: optionName)
                settings.save(path: path)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

        end
    end
end
