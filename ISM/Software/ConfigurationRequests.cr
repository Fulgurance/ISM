class ISM::Software

    def requestConfigurationAddition(*, path : String, keyword : String, value : String)
        requestSetting(path: path, keyword: keyword, value: value, operation: Default::Addition)
    rescue ismFailure
        ISM::Error.propagate(ismFailure)
    end

    def requestConfigurationUpdate(*, path : String, keyword : String, value : String)
        requestSetting(path: path, keyword: keyword, value: value, operation: Default::UpdateSetting)
    rescue ismFailure
        ISM::Error.propagate(ismFailure)
    end

    def requestConfigurationRemoval(*, path : String, keyword : String)
        requestSetting(path: path, keyword: keyword, value: nil, operation: Default::Removal)
    rescue ismFailure
        ISM::Error.propagate(ismFailure)
    end

    # Only the staged distribution may change here. Publication still checks
    # ownership and merges the defaults with the administrator's choices.
    private def requestSetting(*, path : String, keyword : String, value : String?, operation : Symbol)
        error = ArgumentError.new(Default::InvalidRequest % path.inspect)

        unless @toolPhase == LocalTools::Default::Stage && Configuration.safePath?(path: path)
            raise error
        end

        config = Configuration::Lifecycle.load(software: @information)
        file = config.try(&.files.find { |item| item.path == path })

        unless file && !file.grammar.scoped?
            raise error
        end

        candidates = file.entries.select { |item| item.keyword == keyword }

        entry = candidates.first?

        unless candidates.size == 1 && entry && !entry.multiple && !entry.secret? && entry.operations.includes?(operation.to_s)
            raise error
        end

        staged = regularFile(path: path, type: Default::Staged)
        before = Configuration::Lifecycle.safeRead(path: staged)
        parser = Configuration::Parser.open(file: file, text: before)
        parser.validate
        count = parser.occurrences(entry: entry).size

        unless count == (operation == Default::Addition ? 0 : 1)
            raise error
        end

        updated = parser.change(entry: entry, value: value)
        updated.validate

        if updated.text != before
            writeFile(path: scopedPath(path: path, type: Default::Staged), data: updated.text)
        end
    rescue ismFailure
        ISM::Error.propagate(ismFailure)
    end
end
