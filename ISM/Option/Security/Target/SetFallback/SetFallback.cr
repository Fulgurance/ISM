class ISM::Option::Security::Target::SetFallback < ISM::Option::Security::Change

    def initialize
        super(shortText: Default::ShortText, longText: Default::LongText, description: Default::Description,
              usage: Default::Usage, examples: Default::Examples, minimumArguments: 1,
              subjectFirst: true, optionalSubject: true)
    end
end
