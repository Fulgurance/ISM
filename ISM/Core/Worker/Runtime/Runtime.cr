require "json"

# Standalone worker. Its only connections are a typed request stream and replies.
module ISM

    module Error

        def self.propagate(exception)
            raise exception
        rescue failure
            raise failure
        end

    end

    class Software

        alias State = Tuple(Bool, Hash(String, String))
        @buildDirectory : Bool
        @buildDirectoryNames : Hash(String, String)

        def initialize(state : State)
            @buildDirectory, @buildDirectoryNames = state
        end

        private def exchange(operation : String, values : Array(String))
            STDOUT.puts({operation, @buildDirectory, @buildDirectoryNames, values}.to_json)
            STDOUT.flush
            STDIN.read_line
        rescue failure
            ISM::Error.propagate(failure)
        end

        def finish
            exchange(operation: "finish", values: Array(String).new)
        rescue failure
            ISM::Error.propagate(failure)
        end

        def runMakeCommand(arguments = String.new, path = String.new, environment = Hash(String, String).new)
            exchange(operation: "runMakeCommand", values: [arguments.to_json, path.to_json, environment.to_json])
            nil
        rescue failure
            ISM::Error.propagate(failure)
        end

        def runAutoconfCommand(arguments = String.new, path = String.new, environment = Hash(String, String).new)
            exchange(operation: "runAutoconfCommand", values: [arguments.to_json, path.to_json, environment.to_json])
            nil
        rescue failure
            ISM::Error.propagate(failure)
        end

        def runAutoreconfCommand(arguments = String.new, path = String.new, environment = Hash(String, String).new)
            exchange(operation: "runAutoreconfCommand", values: [arguments.to_json, path.to_json, environment.to_json])
            nil
        rescue failure
            ISM::Error.propagate(failure)
        end

        def runCmakeCommand(arguments = String.new, path = String.new, environment = Hash(String, String).new)
            exchange(operation: "runCmakeCommand", values: [arguments.to_json, path.to_json, environment.to_json])
            nil
        rescue failure
            ISM::Error.propagate(failure)
        end

        def runQmakeCommand(arguments = String.new, path = String.new, environment = Hash(String, String).new)
            exchange(operation: "runQmakeCommand", values: [arguments.to_json, path.to_json, environment.to_json])
            nil
        rescue failure
            ISM::Error.propagate(failure)
        end

        def runMesonCommand(arguments = String.new, path = String.new, environment = Hash(String, String).new)
            exchange(operation: "runMesonCommand", values: [arguments.to_json, path.to_json, environment.to_json])
            nil
        rescue failure
            ISM::Error.propagate(failure)
        end

        def runNinjaCommand(arguments = String.new, path = String.new, environment = Hash(String, String).new)
            exchange(operation: "runNinjaCommand", values: [arguments.to_json, path.to_json, environment.to_json])
            nil
        rescue failure
            ISM::Error.propagate(failure)
        end

        def compileCSource(*, source : String, output : String, type : Symbol)
            exchange(operation: "compileCSource", values: [source.to_json, output.to_json, type.to_json])
            nil
        rescue failure
            ISM::Error.propagate(failure)
        end

        def runCargoCommand(arguments : String, path = String.new, environment = Hash(String, String).new)
            exchange(operation: "runCargoCommand", values: [arguments.to_json, path.to_json, environment.to_json])
            nil
        rescue failure
            ISM::Error.propagate(failure)
        end

        def decompressFile(*, file : String, path : String)
            exchange(operation: "decompressFile", values: [file.to_json, path.to_json])
            nil
        rescue failure
            ISM::Error.propagate(failure)
        end

        def getLocalToolOutput(*, name : String)
            String.from_json(exchange(operation: "getLocalToolOutput", values: [name.to_json]))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def localToolPath(*, name : String)
            String.from_json(exchange(operation: "localToolPath", values: [name.to_json]))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def runLocalTool(*, name : String, path : String, arguments = String.new, environment = Hash(String, String).new)
            exchange(operation: "runLocalTool", values: [name.to_json, path.to_json, arguments.to_json, environment.to_json])
            nil
        rescue failure
            ISM::Error.propagate(failure)
        end

        def requestConfigurationAddition(*, path : String, keyword : String, value : String)
            exchange(operation: "requestConfigurationAddition", values: [path.to_json, keyword.to_json, value.to_json])
            nil
        rescue failure
            ISM::Error.propagate(failure)
        end

        def requestConfigurationUpdate(*, path : String, keyword : String, value : String)
            exchange(operation: "requestConfigurationUpdate", values: [path.to_json, keyword.to_json, value.to_json])
            nil
        rescue failure
            ISM::Error.propagate(failure)
        end

        def requestConfigurationRemoval(*, path : String, keyword : String)
            exchange(operation: "requestConfigurationRemoval", values: [path.to_json, keyword.to_json])
            nil
        rescue failure
            ISM::Error.propagate(failure)
        end

        def additionalSource(*, file : String)
            String.from_json(exchange(operation: "additionalSource", values: [file.to_json]))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def prepareCertificateStore(*, configuration : String, nss : Bool)
            exchange(operation: "prepareCertificateStore", values: [configuration.to_json, nss.to_json])
            nil
        rescue failure
            ISM::Error.propagate(failure)
        end

        def declareDefaultSymlink(path : String, target : String, versionSeries : Int32 | String | Nil = nil)
            exchange(operation: "declareDefaultSymlink", values: [path.to_json, target.to_json, versionSeries.to_json])
            nil
        rescue failure
            ISM::Error.propagate(failure)
        end

        def option(name : String)
            Bool.from_json(exchange(operation: "option", values: [name.to_json]))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def component(name : String)
            String.from_json(exchange(operation: "component", values: [name.to_json]))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def get(*, variable : String)
            String.from_json(exchange(operation: "get", values: [variable.to_json]))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def variableExists?(*, name : String)
            Bool.from_json(exchange(operation: "variableExists?", values: [name.to_json]))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def activeOptionNames
            Array(String).from_json(exchange(operation: "activeOptionNames", values: Array(String).new))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def extraCxxFlags
            String.from_json(exchange(operation: "extraCxxFlags", values: Array(String).new))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def linkerFlags
            String.from_json(exchange(operation: "linkerFlags", values: Array(String).new))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def architecture
            String.from_json(exchange(operation: "currentArchitecture", values: Array(String).new))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def isGreatestVersion
            Bool.from_json(exchange(operation: "isGreatestVersion", values: Array(String).new))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def softwareIsInstalled(softwareName : String)
            Bool.from_json(exchange(operation: "softwareIsInstalled", values: [softwareName.to_json]))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def version
            String.from_json(exchange(operation: "version", values: Array(String).new))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def versionName
            String.from_json(exchange(operation: "versionName", values: Array(String).new))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def name
            String.from_json(exchange(operation: "name", values: Array(String).new))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def passEnabled
            Bool.from_json(exchange(operation: "passEnabled", values: Array(String).new))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def versionFamily
            String.from_json(exchange(operation: "versionFamily", values: Array(String).new))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def majorVersion
            Int32.from_json(exchange(operation: "majorVersion", values: Array(String).new))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def minorVersion
            Int32.from_json(exchange(operation: "minorVersion", values: Array(String).new))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def patchVersion
            Int32.from_json(exchange(operation: "patchVersion", values: Array(String).new))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def softwareVersion(fullName : String)
            String.from_json(exchange(operation: "softwareVersion", values: [fullName.to_json]))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def softwareMajorVersion(fullName : String)
            Int32.from_json(exchange(operation: "softwareMajorVersion", values: [fullName.to_json]))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def softwareMinorVersion(fullName : String)
            Int32.from_json(exchange(operation: "softwareMinorVersion", values: [fullName.to_json]))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def softwarePatchVersion(fullName : String)
            Int32.from_json(exchange(operation: "softwarePatchVersion", values: [fullName.to_json]))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def dependencyVersion(fullName : String)
            String.from_json(exchange(operation: "dependencyVersion", values: [fullName.to_json]))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def dependencyMajorVersion(fullName : String)
            Int32.from_json(exchange(operation: "dependencyMajorVersion", values: [fullName.to_json]))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def dependencyMinorVersion(fullName : String)
            Int32.from_json(exchange(operation: "dependencyMinorVersion", values: [fullName.to_json]))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def dependencyPatchVersion(fullName : String)
            Int32.from_json(exchange(operation: "dependencyPatchVersion", values: [fullName.to_json]))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def fileExtension(*, path : String)
            String.from_json(exchange(operation: "fileExtension", values: [path.to_json]))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def fileStem(*, path : String)
            String.from_json(exchange(operation: "fileStem", values: [path.to_json]))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def pathNormalize(*, path : String)
            String.from_json(exchange(operation: "pathNormalize", values: [path.to_json]))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def pathAbsolute?(*, path : String)
            Bool.from_json(exchange(operation: "pathAbsolute?", values: [path.to_json]))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def pathRelative?(*, path : String)
            Bool.from_json(exchange(operation: "pathRelative?", values: [path.to_json]))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def pathParts(*, path : String)
            Array(String).from_json(exchange(operation: "pathParts", values: [path.to_json]))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def pathParent(*, path : String)
            String.from_json(exchange(operation: "pathParent", values: [path.to_json]))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def pathParents(*, path : String)
            Array(String).from_json(exchange(operation: "pathParents", values: [path.to_json]))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def pathJoin(*, parts : Array(String))
            String.from_json(exchange(operation: "pathJoin", values: [parts.to_json]))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def pathSibling(*, path : String, name : String)
            String.from_json(exchange(operation: "pathSibling", values: [path.to_json, name.to_json]))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def pathRelativeTo(*, path : String, base : String)
            String.from_json(exchange(operation: "pathRelativeTo", values: [path.to_json, base.to_json]))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def pathExpand(*, path : String, base : String)
            String.from_json(exchange(operation: "pathExpand", values: [path.to_json, base.to_json]))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def isFile?(*, path : String, type : Symbol)
            Bool.from_json(exchange(operation: "isFile?", values: [path.to_json, type.to_json]))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def fileExists?(*, path : String, type : Symbol)
            Bool.from_json(exchange(operation: "fileExists?", values: [path.to_json, type.to_json]))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def dirExists?(*, path : String, type : Symbol)
            Bool.from_json(exchange(operation: "dirExists?", values: [path.to_json, type.to_json]))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def dirEmpty?(*, path : String, type : Symbol)
            Bool.from_json(exchange(operation: "dirEmpty?", values: [path.to_json, type.to_json]))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def linkTarget(*, path : String, type : Symbol)
            String.from_json(exchange(operation: "linkTarget", values: [path.to_json, type.to_json]))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def filePermissions(*, path : String, type : Symbol)
            Int64.from_json(exchange(operation: "filePermissions", values: [path.to_json, type.to_json]))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def fileModificationTime(*, path : String, type : Symbol)
            Time.from_json(exchange(operation: "fileModificationTime", values: [path.to_json, type.to_json]))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def fileEmpty?(*, path : String, type : Symbol)
            Bool.from_json(exchange(operation: "fileEmpty?", values: [path.to_json, type.to_json]))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def fileReadable?(*, path : String, type : Symbol)
            Bool.from_json(exchange(operation: "fileReadable?", values: [path.to_json, type.to_json]))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def fileExecutable?(*, path : String, type : Symbol)
            Bool.from_json(exchange(operation: "fileExecutable?", values: [path.to_json, type.to_json]))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def fileWritable?(*, path : String, type : Symbol)
            Bool.from_json(exchange(operation: "fileWritable?", values: [path.to_json, type.to_json]))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def fileSize(*, path : String, type : Symbol)
            Int64.from_json(exchange(operation: "fileSize", values: [path.to_json, type.to_json]))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def fileSame?(*, first : String, second : String, type : Symbol)
            Bool.from_json(exchange(operation: "fileSame?", values: [first.to_json, second.to_json, type.to_json]))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def fileSameContent?(*, first : String, second : String, type : Symbol)
            Bool.from_json(exchange(operation: "fileSameContent?", values: [first.to_json, second.to_json, type.to_json]))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def dirSymlinks(*, path : String, type : Symbol)
            Array(String).from_json(exchange(operation: "dirSymlinks", values: [path.to_json, type.to_json]))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def dirFiles(*, path : String, type : Symbol)
            Array(String).from_json(exchange(operation: "dirFiles", values: [path.to_json, type.to_json]))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def dirDirectories(*, path : String, type : Symbol)
            Array(String).from_json(exchange(operation: "dirDirectories", values: [path.to_json, type.to_json]))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def dirEach(*, path : String, type : Symbol, &)
            dirEntries(path: path, type: type).each { |entry| yield entry }
        rescue failure
            ISM::Error.propagate(failure)
        end

        def dirEntries(*, path : String, type : Symbol)
            Array(String).from_json(exchange(operation: "dirEntries", values: [path.to_json, type.to_json]))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def createHardLink(*, path : String, type : Symbol, target : String)
            exchange(operation: "createHardLink", values: [path.to_json, type.to_json, target.to_json])
            nil
        rescue failure
            ISM::Error.propagate(failure)
        end

        def moveDirectory(*, path : String, type : Symbol, destination : String)
            exchange(operation: "moveDirectory", values: [path.to_json, type.to_json, destination.to_json])
            nil
        rescue failure
            ISM::Error.propagate(failure)
        end

        def discardStagedTimezone
            exchange(operation: "discardStagedTimezone", values: Array(String).new)
            nil
        rescue failure
            ISM::Error.propagate(failure)
        end

        def isSymlink?(*, path : String, type : Symbol)
            Bool.from_json(exchange(operation: "isSymlink?", values: [path.to_json, type.to_json]))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def isDir?(*, path : String, type : Symbol)
            Bool.from_json(exchange(operation: "isDir?", values: [path.to_json, type.to_json]))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def pathExists?(*, path : String, type : Symbol)
            Bool.from_json(exchange(operation: "pathExists?", values: [path.to_json, type.to_json]))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def pathBasename(*, path : String)
            String.from_json(exchange(operation: "pathBasename", values: [path.to_json]))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def pathDirectory(*, path : String)
            String.from_json(exchange(operation: "pathDirectory", values: [path.to_json]))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def dirMatch(*, path : String, pattern : String, type : Symbol)
            Array(String).from_json(exchange(operation: "dirMatch", values: [path.to_json, pattern.to_json, type.to_json]))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def dirRecursiveFiles(*, path : String)
            Array(String).from_json(exchange(operation: "dirRecursiveFiles", values: [path.to_json]))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def dirContent(path : String, matchHidden = false)
            Array(String).from_json(exchange(operation: "dirContent", values: [path.to_json, matchHidden.to_json]))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def copyFile(path : String, targetPath : String)
            exchange(operation: "copyFile", values: [path.to_json, targetPath.to_json])
            nil
        rescue failure
            ISM::Error.propagate(failure)
        end

        def copyDirectory(path : String, targetPath : String)
            exchange(operation: "copyDirectory", values: [path.to_json, targetPath.to_json])
            nil
        rescue failure
            ISM::Error.propagate(failure)
        end

        def moveFile(path : String, newPath : String)
            exchange(operation: "moveFile", values: [path.to_json, newPath.to_json])
            nil
        rescue failure
            ISM::Error.propagate(failure)
        end

        def createDirectory(path : String)
            exchange(operation: "createDirectory", values: [path.to_json])
            nil
        rescue failure
            ISM::Error.propagate(failure)
        end

        def deleteDirectory(path : String)
            exchange(operation: "deleteDirectory", values: [path.to_json])
            nil
        rescue failure
            ISM::Error.propagate(failure)
        end

        def deleteFile(path : String)
            exchange(operation: "deleteFile", values: [path.to_json])
            nil
        rescue failure
            ISM::Error.propagate(failure)
        end

        def createSymlink(target : String, path : String, type : Symbol)
            exchange(operation: "createSymlink", values: [target.to_json, path.to_json, type.to_json])
            nil
        rescue failure
            ISM::Error.propagate(failure)
        end

        def createFile(path : String)
            exchange(operation: "createFile", values: [path.to_json])
            nil
        rescue failure
            ISM::Error.propagate(failure)
        end

        def addMissingFileContent(path : String, data : String)
            exchange(operation: "addMissingFileContent", values: [path.to_json, data.to_json])
            nil
        rescue failure
            ISM::Error.propagate(failure)
        end

        def replaceFileText(path : String, text : String, newText : String)
            exchange(operation: "replaceFileText", values: [path.to_json, text.to_json, newText.to_json])
            nil
        rescue failure
            ISM::Error.propagate(failure)
        end

        def replaceMatchingFileLine(path : String, text : String, newLine : String)
            exchange(operation: "replaceMatchingFileLine", values: [path.to_json, text.to_json, newLine.to_json])
            nil
        rescue failure
            ISM::Error.propagate(failure)
        end

        def replaceFileTextAtLine(path : String, text : String, newText : String,lineNumber : UInt64)
            exchange(operation: "replaceFileTextAtLine", values: [path.to_json, text.to_json, newText.to_json, lineNumber.to_json])
            nil
        rescue failure
            ISM::Error.propagate(failure)
        end

        def deleteFileLine(path : String, lineNumber : UInt64)
            exchange(operation: "deleteFileLine", values: [path.to_json, lineNumber.to_json])
            nil
        rescue failure
            ISM::Error.propagate(failure)
        end

        def writeFile(path : String, data : String)
            exchange(operation: "writeFile", values: [path.to_json, data.to_json])
            nil
        rescue failure
            ISM::Error.propagate(failure)
        end

        def appendToFile(path : String, data : String)
            exchange(operation: "appendToFile", values: [path.to_json, data.to_json])
            nil
        rescue failure
            ISM::Error.propagate(failure)
        end

        def appendFromFile(path : String, fromPath : String)
            exchange(operation: "appendFromFile", values: [path.to_json, fromPath.to_json])
            nil
        rescue failure
            ISM::Error.propagate(failure)
        end

        def replaceTextInFiles(path : String, filename : String, text : String, newText : String)
            exchange(operation: "replaceTextInFiles", values: [path.to_json, filename.to_json, text.to_json, newText.to_json])
            nil
        rescue failure
            ISM::Error.propagate(failure)
        end

        def deleteMatchingFiles(path : String, extensions = Array(String).new)
            exchange(operation: "deleteMatchingFiles", values: [path.to_json, extensions.to_json])
            nil
        rescue failure
            ISM::Error.propagate(failure)
        end

        def securityId
            String.from_json(exchange(operation: "securityId", values: Array(String).new))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def autoBuildKernel
            Bool.from_json(exchange(operation: "autoBuildKernel", values: Array(String).new))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def autoDeployServices
            Bool.from_json(exchange(operation: "autoDeployServices", values: Array(String).new))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def buildJobs
            String.from_json(exchange(operation: "buildJobs", values: Array(String).new))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def handleChroot
            Bool.from_json(exchange(operation: "handleChroot", values: Array(String).new))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def targetTriplet
            String.from_json(exchange(operation: "targetTriplet", values: Array(String).new))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def triplet
            String.from_json(exchange(operation: "triplet", values: Array(String).new))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def operatingSystem
            String.from_json(exchange(operation: "operatingSystem", values: Array(String).new))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def abi
            String.from_json(exchange(operation: "abi", values: Array(String).new))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def systemId
            String.from_json(exchange(operation: "systemId", values: Array(String).new))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def systemName
            String.from_json(exchange(operation: "systemName", values: Array(String).new))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def systemFullName
            String.from_json(exchange(operation: "systemFullName", values: Array(String).new))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def systemRelease
            String.from_json(exchange(operation: "systemRelease", values: Array(String).new))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def systemVersion
            String.from_json(exchange(operation: "systemVersion", values: Array(String).new))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def systemVersionId
            String.from_json(exchange(operation: "systemVersionId", values: Array(String).new))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def systemVariant
            String.from_json(exchange(operation: "systemVariant", values: Array(String).new))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def systemVariantId
            String.from_json(exchange(operation: "systemVariantId", values: Array(String).new))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def systemBuildId
            String.from_json(exchange(operation: "systemBuildId", values: Array(String).new))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def systemCodeName
            String.from_json(exchange(operation: "systemCodeName", values: Array(String).new))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def systemCpeName
            String.from_json(exchange(operation: "systemCpeName", values: Array(String).new))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def systemAnsiColor
            String.from_json(exchange(operation: "systemAnsiColor", values: Array(String).new))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def systemDescription
            String.from_json(exchange(operation: "systemDescription", values: Array(String).new))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def systemHomeUrl
            String.from_json(exchange(operation: "systemHomeUrl", values: Array(String).new))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def systemSupportUrl
            String.from_json(exchange(operation: "systemSupportUrl", values: Array(String).new))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def systemBugReportUrl
            String.from_json(exchange(operation: "systemBugReportUrl", values: Array(String).new))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def systemPrivacyPolicyUrl
            String.from_json(exchange(operation: "systemPrivacyPolicyUrl", values: Array(String).new))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def mainKernelName
            String.from_json(exchange(operation: "mainKernelName", values: Array(String).new))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def mainKernelVersion
            String.from_json(exchange(operation: "mainKernelVersion", values: Array(String).new))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def kernelSelected
            Bool.from_json(exchange(operation: "kernelSelected", values: Array(String).new))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def stagedPath
            String.from_json(exchange(operation: "stagedPath", values: Array(String).new))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def targetPath
            String.from_json(exchange(operation: "targetPath", values: Array(String).new))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def toolsPath
            String.from_json(exchange(operation: "toolsPath", values: Array(String).new))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def sourcesPath
            String.from_json(exchange(operation: "sourcesPath", values: Array(String).new))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def workspacePath
            String.from_json(exchange(operation: "workspacePath", values: Array(String).new))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def sourcePath
            String.from_json(exchange(operation: "sourcePath", values: Array(String).new))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def buildPath(entry = "MainBuild")
            String.from_json(exchange(operation: "buildPath", values: [entry.to_json]))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def stagingPath
            String.from_json(exchange(operation: "stagingPath", values: Array(String).new))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def architecture(architecture : String)
            Bool.from_json(exchange(operation: "architecture", values: [architecture.to_json]))
        rescue failure
            ISM::Error.propagate(failure)
        end

        def prepare
            exchange(operation: "prepare", values: Array(String).new)
        rescue failure
            ISM::Error.propagate(failure)
        end

        def configure
            exchange(operation: "configure", values: Array(String).new)
        rescue failure
            ISM::Error.propagate(failure)
        end

        def build
            exchange(operation: "build", values: Array(String).new)
        rescue failure
            ISM::Error.propagate(failure)
        end

        def prepareInstallation
            exchange(operation: "prepareInstallation", values: Array(String).new)
        rescue failure
            ISM::Error.propagate(failure)
        end

    end

end
