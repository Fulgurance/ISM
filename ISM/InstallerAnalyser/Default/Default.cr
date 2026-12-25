module ISM
  class InstallerAnalyser
    module Default
      Target           = "Target"
      Constants        = "Default"
      LanguagePackages = %w(ISM::LanguagePackage::Python ISM::LanguagePackage::Perl ISM::LanguagePackage::PipBootstrap)
      Parents          = %w(ISM::Software ISM::SemiVirtualSoftware ISM::VirtualSoftware ISM::KernelSourcesSoftware ISM::PackagedSoftware ISM::PackagedFirmware) + LanguagePackages
      Hooks            = %w(download check extract patch prepare configure build prepareInstallation)
      Build            = %w(runMakeCommand runAutoconfCommand runAutoreconfCommand runCmakeCommand runQmakeCommand runMesonCommand runNinjaCommand compileCSource runCargoCommand decompressFile getLocalToolOutput localToolPath runLocalTool)
      Files            = %w(fileExtension fileStem pathNormalize pathAbsolute? pathRelative? pathParts pathParent pathParents pathJoin pathSibling pathRelativeTo pathExpand isFile? fileExists? dirExists? dirEmpty? linkTarget filePermissions fileModificationTime fileEmpty? fileReadable? fileExecutable? fileWritable? fileSize fileSame? fileSameContent? dirSymlinks dirFiles dirDirectories dirEach createHardLink moveDirectory discardStagedTimezone isSymlink? isDir? pathExists? pathBasename pathDirectory dirMatch dirRecursiveFiles dirContent copyFile copyDirectory moveFile createDirectory deleteDirectory deleteFile createSymlink createFile addMissingFileContent replaceFileText replaceMatchingFileLine replaceFileTextAtLine deleteFileLine writeFile appendToFile appendFromFile replaceTextInFiles deleteMatchingFiles)
      Package          = %w(requestConfigurationAddition requestConfigurationUpdate requestConfigurationRemoval downloadAddition prepareCertificateStore declareDefaultSymlink option component get variableExists? activeOptionNames extraCxxFlags linkerFlags architecture isGreatestVersion softwareIsInstalled version versionName name passEnabled versionFamily majorVersion minorVersion patchVersion softwareVersion softwareMajorVersion softwareMinorVersion softwarePatchVersion dependencyVersion dependencyMajorVersion dependencyMinorVersion dependencyPatchVersion)
      Paths            = %w(stagedPath rootPath toolsPath sourcesPath workPath sourcePath buildPath stagingPath)
      Settings         = %w(securityId autoBuildKernel autoDeployServices buildJobs handleChroot chrootSystemTarget systemTarget systemTargetArchitecture systemTargetOs systemTargetAbi systemId systemName systemFullName systemRelease systemVersion systemVersionId systemVariant systemVariantId systemBuildId systemCodeName systemCpeName systemAnsiColor systemDescription systemHomeUrl systemSupportUrl systemBugReportUrl systemPrivacyPolicyUrl mainKernelName mainKernelVersion kernelSelected)
      API              = (Build + Files + Package + Paths + Settings).to_set
      Values           = %w(+ - * / // % ** == != < <= > >= <=> =~ !~ & | ^ << >> [] []? []= each each_with_index map select reject find any? all? includes? empty? size first last push join split strip lchop rchop starts_with? ends_with? index rindex sub gsub downcase upcase to_s to_i)
      Variables        = %w(@buildDirectory @buildDirectoryNames @mainSourceDirectoryName)
      ConstantsPattern = /\A[A-Z][A-Za-z0-9_]*\z/
      Helper           = /\Ahelper[A-Z][a-zA-Z0-9_]*[!?]?\z/
      ParentCall       = "super"
      Certificate      = "prepareCertificateStore"
      Stage            = "prepareInstallation"
      Prefix           = "  Installer analysis   "
      Result           = "Installer accepted"
      Results          = "Installers accepted"
      StringType       = "String"
      StringNew        = "new"
      Info             = "@information"
      Version          = "version"
      Self             = "self"
      Format           = "%s:%s:%s"
      Failure          = "Installer rejected"
      Heading          = "Installer analysis"
      Checks           = {"API compliance", "Security policy", "Code restrictions"}
      Accepted         = "Passed"
      Source           = "Source"
      Software         = "Software"
      Operation        = "Operation"
      Rule             = "Reason"
      Stopped          = "Compilation aborted"
      InvalidClass     = "Expected one Target class with an approved installer base"
      InvalidHook      = "Only lifecycle hooks and helper-prefixed methods may be defined"
      InvalidState     = "Only installer build settings and local constants are accessible"
      PhaseCommands = {
        "prepare" => %w(runLocalTool runAutoconfCommand runAutoreconfCommand runMakeCommand),
        "configure" => %w(getLocalToolOutput runAutoconfCommand runAutoreconfCommand runCmakeCommand runMesonCommand runQmakeCommand runLocalTool),
        "build" => %w(localToolPath runCargoCommand runCmakeCommand compileCSource runLocalTool runMakeCommand runMesonCommand runNinjaCommand),
        "prepareInstallation" => %w(runCmakeCommand decompressFile runLocalTool runMakeCommand runMesonCommand runNinjaCommand),
      }
      PhaseDenied      = "Command unavailable in this installer phase"
      NamedOnly        = "Use named arguments for installer operations"
      InvalidCall      = "This call is outside the installer API"
      InvalidNode      = "This construct is outside the installer language policy"
      InvalidParse     = "Unable to analyse installer source"
      InvalidFile      = "Cannot read installer snapshot"
      Tool             = "Process.run"
      Make             = "make"
      MakeAdvice       = "Use runMakeCommand for Make builds"
      Advice           = "Use a dedicated installer API method"
      Pending          = "Checking installer policy"
      Delay            = 80.milliseconds
      SourceLimit      = 1_048_576
    end
  end
end
