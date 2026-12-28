class ISM::Option::Security::Target < ISM::Option::Security::Scope

    def initialize
        super(shortText: Default::ShortText, longText: Default::LongText, description: Default::Description,
              options: Default::Options, usage: Default::Usage, examples: Default::Examples)
    end
end
