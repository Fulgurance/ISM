class ISM::Option::Tools::GenerateCompilationPolicy < ISM::CommandLine::Option

    def initialize
        super(Default::ShortText, Default::LongText, Default::Description,
              usage: Default::Usage, examples: Default::Examples, minimumArguments: 1, multiple: true)
    end

    def start
        request = ARGV[2]
        directory = Dir.exists?(request) ? request : ISM::Option::Software::ShowPatches.resolve(request: request).mainDirectoryPath

        ISM::Core::SystemCalls.generate(directory: directory, measurements: ARGV[3]? || Default::Measurements)
    rescue failure
        ISM::Error.report(failure)
    end

end
