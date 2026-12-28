class ISM::Option::Security::Target::ResetFallback < ISM::Option::Security::Change

    def initialize
        super(shortText: Default::ShortText, longText: Default::LongText, description: Default::Description,
              usage: Default::Usage, examples: Default::Examples, minimumArguments: 0,
              subjectFirst: false, optionalSubject: false)
    end
end
