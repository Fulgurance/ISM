class ISM::Core::Worker

    private def dispatch(target : Software, operation : String, values : Array(String))
        case operation
        when "runMakeCommand"
            target.runMakeCommand(arguments: String.from_json(values[0]), path: String.from_json(values[1]), environment: Hash(String, String).from_json(values[2]))
            nil.to_json
        when "runAutoconfCommand"
            target.runAutoconfCommand(arguments: String.from_json(values[0]), path: String.from_json(values[1]), environment: Hash(String, String).from_json(values[2]))
            nil.to_json
        when "runAutoreconfCommand"
            target.runAutoreconfCommand(arguments: String.from_json(values[0]), path: String.from_json(values[1]), environment: Hash(String, String).from_json(values[2]))
            nil.to_json
        when "runCmakeCommand"
            target.runCmakeCommand(arguments: String.from_json(values[0]), path: String.from_json(values[1]), environment: Hash(String, String).from_json(values[2]))
            nil.to_json
        when "runQmakeCommand"
            target.runQmakeCommand(arguments: String.from_json(values[0]), path: String.from_json(values[1]), environment: Hash(String, String).from_json(values[2]))
            nil.to_json
        when "runMesonCommand"
            target.runMesonCommand(arguments: String.from_json(values[0]), path: String.from_json(values[1]), environment: Hash(String, String).from_json(values[2]))
            nil.to_json
        when "runNinjaCommand"
            target.runNinjaCommand(arguments: String.from_json(values[0]), path: String.from_json(values[1]), environment: Hash(String, String).from_json(values[2]))
            nil.to_json
        when "compileCSource"
            target.compileCSource(source: String.from_json(values[0]), output: String.from_json(values[1]), type: kind(value: values[2]))
            nil.to_json
        when "runCargoCommand"
            target.runCargoCommand(arguments: String.from_json(values[0]), path: String.from_json(values[1]), environment: Hash(String, String).from_json(values[2]))
            nil.to_json
        when "decompressFile"
            target.decompressFile(file: String.from_json(values[0]), path: String.from_json(values[1]))
            nil.to_json
        when "getLocalToolOutput"
            target.getLocalToolOutput(name: String.from_json(values[0])).to_json
        when "localToolPath"
            target.localToolPath(name: String.from_json(values[0])).to_json
        when "runLocalTool"
            target.runLocalTool(name: String.from_json(values[0]), path: String.from_json(values[1]), arguments: String.from_json(values[2]), environment: Hash(String, String).from_json(values[3]))
            nil.to_json
        when "requestConfigurationAddition"
            target.requestConfigurationAddition(path: String.from_json(values[0]), keyword: String.from_json(values[1]), value: String.from_json(values[2]))
            nil.to_json
        when "requestConfigurationUpdate"
            target.requestConfigurationUpdate(path: String.from_json(values[0]), keyword: String.from_json(values[1]), value: String.from_json(values[2]))
            nil.to_json
        when "requestConfigurationRemoval"
            target.requestConfigurationRemoval(path: String.from_json(values[0]), keyword: String.from_json(values[1]))
            nil.to_json
        when "additionalSource"
            target.additionalSource(file: String.from_json(values[0])).to_json
        when "prepareCertificateStore"
            target.prepareCertificateStore(configuration: String.from_json(values[0]), nss: Bool.from_json(values[1]))
            nil.to_json
        when "declareDefaultSymlink"
            target.declareDefaultSymlink(path: String.from_json(values[0]), target: String.from_json(values[1]), versionSeries: Union(Int32, String, Nil).from_json(values[2]))
            nil.to_json
        when "option"
            target.option(name: String.from_json(values[0])).to_json
        when "component"
            target.component(name: String.from_json(values[0])).to_json
        when "get"
            target.get(variable: String.from_json(values[0])).to_json
        when "variableExists?"
            target.variableExists?(name: String.from_json(values[0])).to_json
        when "activeOptionNames"
            target.activeOptionNames.to_json
        when "extraCxxFlags"
            target.extraCxxFlags.to_json
        when "linkerFlags"
            target.linkerFlags.to_json
        when "currentArchitecture"
            target.architecture.to_json
        when "isGreatestVersion"
            target.isGreatestVersion.to_json
        when "softwareIsInstalled"
            target.softwareIsInstalled(softwareName: String.from_json(values[0])).to_json
        when "version"
            target.version.to_json
        when "versionName"
            target.versionName.to_json
        when "name"
            target.name.to_json
        when "passEnabled"
            target.passEnabled.to_json
        when "versionFamily"
            target.versionFamily.to_json
        when "majorVersion"
            target.majorVersion.to_json
        when "minorVersion"
            target.minorVersion.to_json
        when "patchVersion"
            target.patchVersion.to_json
        when "softwareVersion"
            target.softwareVersion(fullName: String.from_json(values[0])).to_json
        when "softwareMajorVersion"
            target.softwareMajorVersion(fullName: String.from_json(values[0])).to_json
        when "softwareMinorVersion"
            target.softwareMinorVersion(fullName: String.from_json(values[0])).to_json
        when "softwarePatchVersion"
            target.softwarePatchVersion(fullName: String.from_json(values[0])).to_json
        when "dependencyVersion"
            target.dependencyVersion(fullName: String.from_json(values[0])).to_json
        when "dependencyMajorVersion"
            target.dependencyMajorVersion(fullName: String.from_json(values[0])).to_json
        when "dependencyMinorVersion"
            target.dependencyMinorVersion(fullName: String.from_json(values[0])).to_json
        when "dependencyPatchVersion"
            target.dependencyPatchVersion(fullName: String.from_json(values[0])).to_json
        when "fileExtension"
            target.fileExtension(path: String.from_json(values[0])).to_json
        when "fileStem"
            target.fileStem(path: String.from_json(values[0])).to_json
        when "pathNormalize"
            target.pathNormalize(path: String.from_json(values[0])).to_json
        when "pathAbsolute?"
            target.pathAbsolute?(path: String.from_json(values[0])).to_json
        when "pathRelative?"
            target.pathRelative?(path: String.from_json(values[0])).to_json
        when "pathParts"
            target.pathParts(path: String.from_json(values[0])).to_json
        when "pathParent"
            target.pathParent(path: String.from_json(values[0])).to_json
        when "pathParents"
            target.pathParents(path: String.from_json(values[0])).to_json
        when "pathJoin"
            target.pathJoin(parts: Array(String).from_json(values[0])).to_json
        when "pathSibling"
            target.pathSibling(path: String.from_json(values[0]), name: String.from_json(values[1])).to_json
        when "pathRelativeTo"
            target.pathRelativeTo(path: String.from_json(values[0]), base: String.from_json(values[1])).to_json
        when "pathExpand"
            target.pathExpand(path: String.from_json(values[0]), base: String.from_json(values[1])).to_json
        when "isFile?"
            target.isFile?(path: String.from_json(values[0]), type: kind(value: values[1])).to_json
        when "fileExists?"
            target.fileExists?(path: String.from_json(values[0]), type: kind(value: values[1])).to_json
        when "dirExists?"
            target.dirExists?(path: String.from_json(values[0]), type: kind(value: values[1])).to_json
        when "dirEmpty?"
            target.dirEmpty?(path: String.from_json(values[0]), type: kind(value: values[1])).to_json
        when "linkTarget"
            target.linkTarget(path: String.from_json(values[0]), type: kind(value: values[1])).to_json
        when "filePermissions"
            target.filePermissions(path: String.from_json(values[0]), type: kind(value: values[1])).to_json
        when "fileModificationTime"
            target.fileModificationTime(path: String.from_json(values[0]), type: kind(value: values[1])).to_json
        when "fileEmpty?"
            target.fileEmpty?(path: String.from_json(values[0]), type: kind(value: values[1])).to_json
        when "fileReadable?"
            target.fileReadable?(path: String.from_json(values[0]), type: kind(value: values[1])).to_json
        when "fileExecutable?"
            target.fileExecutable?(path: String.from_json(values[0]), type: kind(value: values[1])).to_json
        when "fileWritable?"
            target.fileWritable?(path: String.from_json(values[0]), type: kind(value: values[1])).to_json
        when "fileSize"
            target.fileSize(path: String.from_json(values[0]), type: kind(value: values[1])).to_json
        when "fileSame?"
            target.fileSame?(first: String.from_json(values[0]), second: String.from_json(values[1]), type: kind(value: values[2])).to_json
        when "fileSameContent?"
            target.fileSameContent?(first: String.from_json(values[0]), second: String.from_json(values[1]), type: kind(value: values[2])).to_json
        when "dirSymlinks"
            target.dirSymlinks(path: String.from_json(values[0]), type: kind(value: values[1])).to_json
        when "dirFiles"
            target.dirFiles(path: String.from_json(values[0]), type: kind(value: values[1])).to_json
        when "dirDirectories"
            target.dirDirectories(path: String.from_json(values[0]), type: kind(value: values[1])).to_json
        when "dirEntries"
            entries = Array(String).new
            target.dirEach(path: String.from_json(values[0]), type: kind(value: values[1])) { |entry| entries << entry }
            entries.to_json
        when "createHardLink"
            target.createHardLink(path: String.from_json(values[0]), type: kind(value: values[1]), target: String.from_json(values[2]))
            nil.to_json
        when "moveDirectory"
            target.moveDirectory(path: String.from_json(values[0]), type: kind(value: values[1]), destination: String.from_json(values[2]))
            nil.to_json
        when "discardStagedTimezone"
            target.discardStagedTimezone
            nil.to_json
        when "isSymlink?"
            target.isSymlink?(path: String.from_json(values[0]), type: kind(value: values[1])).to_json
        when "isDir?"
            target.isDir?(path: String.from_json(values[0]), type: kind(value: values[1])).to_json
        when "pathExists?"
            target.pathExists?(path: String.from_json(values[0]), type: kind(value: values[1])).to_json
        when "pathBasename"
            target.pathBasename(path: String.from_json(values[0])).to_json
        when "pathDirectory"
            target.pathDirectory(path: String.from_json(values[0])).to_json
        when "dirMatch"
            target.dirMatch(path: String.from_json(values[0]), pattern: String.from_json(values[1]), type: kind(value: values[2])).to_json
        when "dirRecursiveFiles"
            target.dirRecursiveFiles(path: String.from_json(values[0])).to_json
        when "dirContent"
            target.dirContent(path: String.from_json(values[0]), matchHidden: Bool.from_json(values[1])).to_json
        when "copyFile"
            target.copyFile(path: String.from_json(values[0]), targetPath: String.from_json(values[1]))
            nil.to_json
        when "copyDirectory"
            target.copyDirectory(path: String.from_json(values[0]), targetPath: String.from_json(values[1]))
            nil.to_json
        when "moveFile"
            target.moveFile(path: String.from_json(values[0]), newPath: String.from_json(values[1]))
            nil.to_json
        when "createDirectory"
            target.createDirectory(path: String.from_json(values[0]))
            nil.to_json
        when "deleteDirectory"
            target.deleteDirectory(path: String.from_json(values[0]))
            nil.to_json
        when "deleteFile"
            target.deleteFile(path: String.from_json(values[0]))
            nil.to_json
        when "createSymlink"
            target.createSymlink(target: String.from_json(values[0]), path: String.from_json(values[1]), type: kind(value: values[2]))
            nil.to_json
        when "createFile"
            target.createFile(path: String.from_json(values[0]))
            nil.to_json
        when "addMissingFileContent"
            target.addMissingFileContent(path: String.from_json(values[0]), data: String.from_json(values[1]))
            nil.to_json
        when "replaceFileText"
            target.replaceFileText(path: String.from_json(values[0]), text: String.from_json(values[1]), newText: String.from_json(values[2]))
            nil.to_json
        when "replaceMatchingFileLine"
            target.replaceMatchingFileLine(path: String.from_json(values[0]), text: String.from_json(values[1]), newLine: String.from_json(values[2]))
            nil.to_json
        when "replaceFileTextAtLine"
            target.replaceFileTextAtLine(path: String.from_json(values[0]), text: String.from_json(values[1]), newText: String.from_json(values[2]), lineNumber: UInt64.from_json(values[3]))
            nil.to_json
        when "deleteFileLine"
            target.deleteFileLine(path: String.from_json(values[0]), lineNumber: UInt64.from_json(values[1]))
            nil.to_json
        when "writeFile"
            target.writeFile(path: String.from_json(values[0]), data: String.from_json(values[1]))
            nil.to_json
        when "appendToFile"
            target.appendToFile(path: String.from_json(values[0]), data: String.from_json(values[1]))
            nil.to_json
        when "appendFromFile"
            target.appendFromFile(path: String.from_json(values[0]), fromPath: String.from_json(values[1]))
            nil.to_json
        when "replaceTextInFiles"
            target.replaceTextInFiles(path: String.from_json(values[0]), filename: String.from_json(values[1]), text: String.from_json(values[2]), newText: String.from_json(values[3]))
            nil.to_json
        when "deleteMatchingFiles"
            target.deleteMatchingFiles(path: String.from_json(values[0]), extensions: Array(String).from_json(values[1]))
            nil.to_json
        when "securityId"
            target.securityId.to_json
        when "autoBuildKernel"
            target.autoBuildKernel.to_json
        when "autoDeployServices"
            target.autoDeployServices.to_json
        when "buildJobs"
            target.buildJobs.to_json
        when "handleChroot"
            target.handleChroot.to_json
        when "targetTriplet"
            target.targetTriplet.to_json
        when "triplet"
            target.triplet.to_json
        when "operatingSystem"
            target.operatingSystem.to_json
        when "abi"
            target.abi.to_json
        when "systemId"
            target.systemId.to_json
        when "systemName"
            target.systemName.to_json
        when "systemFullName"
            target.systemFullName.to_json
        when "systemRelease"
            target.systemRelease.to_json
        when "systemVersion"
            target.systemVersion.to_json
        when "systemVersionId"
            target.systemVersionId.to_json
        when "systemVariant"
            target.systemVariant.to_json
        when "systemVariantId"
            target.systemVariantId.to_json
        when "systemBuildId"
            target.systemBuildId.to_json
        when "systemCodeName"
            target.systemCodeName.to_json
        when "systemCpeName"
            target.systemCpeName.to_json
        when "systemAnsiColor"
            target.systemAnsiColor.to_json
        when "systemDescription"
            target.systemDescription.to_json
        when "systemHomeUrl"
            target.systemHomeUrl.to_json
        when "systemSupportUrl"
            target.systemSupportUrl.to_json
        when "systemBugReportUrl"
            target.systemBugReportUrl.to_json
        when "systemPrivacyPolicyUrl"
            target.systemPrivacyPolicyUrl.to_json
        when "mainKernelName"
            target.mainKernelName.to_json
        when "mainKernelVersion"
            target.mainKernelVersion.to_json
        when "kernelSelected"
            target.kernelSelected.to_json
        when "stagedPath"
            target.stagedPath.to_json
        when "targetPath"
            target.targetPath.to_json
        when "toolsPath"
            target.toolsPath.to_json
        when "sourcesPath"
            target.sourcesPath.to_json
        when "workspacePath"
            target.workspacePath.to_json
        when "sourcePath"
            target.sourcePath.to_json
        when "buildPath"
            target.buildPath(entry: String.from_json(values[0])).to_json
        when "inSourceBuildPath"
            target.inSourceBuildPath(entry: String.from_json(values[0])).to_json
        when "stagingPath"
            target.stagingPath.to_json
        when "architecture"
            target.architecture(architecture: String.from_json(values[0])).to_json
        else
            raise ArgumentError.new(Default::Invalid)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

end
