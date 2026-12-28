class ISM::Option::Security::Host::SetImplementation < ISM::Option::Security::Change

    def initialize
        super(shortText: Default::ShortText, longText: Default::LongText, description: Default::Description,
              usage: Default::Usage, examples: Default::Examples, minimumArguments: 2,
              subjectFirst: true, optionalSubject: false)
    end
end
