module ISM
  class InstallerAnalyser
    module Default
      Target           = "Target"
      Constants        = "Default"
      Parents          = %w(ISM::Software ISM::SemiVirtualSoftware ISM::VirtualSoftware ISM::KernelSourcesSoftware ISM::PackagedSoftware ISM::PackagedFirmware ISM::PythonPackageSoftware ISM::PythonPackageSoftware::Source)
      Hooks            = %w(download check extract patch prepare configure build prepareInstallation install deploy clean showInformations)
      Build            = %w(runConfigureCommand runMakeCommand runPerlMakefileCommand runAutoconfCommand runAutoreconfCommand runCmakeCommand runQmakeCommand runMesonCommand runNinjaCommand runGccCommand runCargoCommand runXargoCommand runCrystalCommand runPythonCommand runMakeinfoCommand runGunzipCommand getLocalToolOutput localToolPath runLocalTool)
      Files            = %w(fileExtension fileStem pathNormalize pathAbsolute? pathRelative? pathParts pathParent pathParents pathJoin pathSibling pathRelativeTo pathExpand isFile? fileExists? dirExists? dirEmpty? linkTarget filePermissions fileModificationTime fileEmpty? fileReadable? fileExecutable? fileWritable? fileSize fileSame? fileSameContent? dirSymlinks dirFiles dirDirectories dirEach createHardLink moveDirectory discardStagedTimezone isSymlink? isDir? pathExists? pathBasename pathDirectory dirMatch dirRecursiveFiles dirContent copyFile copyDirectory moveFile createDirectory deleteDirectory deleteFile createSymlink createFile addMissingFileContent replaceFileText replaceMatchingFileLine replaceFileTextAtLine deleteFileLine writeFile appendToFile appendFromFile replaceTextInFiles deleteMatchingFiles)
      Package          = %w(requestConfigurationAddition requestConfigurationUpdate requestConfigurationRemoval downloadAddition prepareOpenrcServiceInstallation declareDefaultSymlink option component get variableExists? activeOptionNames extraCxxFlags linkerFlags architecture isGreatestVersion softwareIsInstalled version versionName name passEnabled majorVersion minorVersion patchVersion softwareVersion softwareMajorVersion softwareMinorVersion softwarePatchVersion dependencyVersion dependencyMajorVersion dependencyMinorVersion dependencyPatchVersion showInfo showInfoCode)
      Paths            = %w(stagedPath rootPath toolsPath sourcesPath workPath sourcePath buildPath stagingPath)
      Settings         = %w(securityId autoBuildKernel autoDeployServices makeOptions handleChroot chrootSystemTarget systemTarget systemTargetArchitecture systemTargetOs systemTargetAbi systemId systemName systemFullName systemRelease systemVersion systemVersionId systemVariant systemVariantId systemBuildId systemCodeName systemCpeName systemAnsiColor systemDescription systemHomeUrl systemSupportUrl systemBugReportUrl systemPrivacyPolicyUrl mainKernelName mainKernelVersion kernelSelected)
      Restricted       = %w(recordHandleChroot recordCrossToolchainAsFullyBuilt prepareChrootFileSystem runAlsactlCommand runGdkPixbufQueryLoadersCommand runGlibCompileSchemasCommand runGtkQueryImmodules3Command runGtkUpdateIconCacheCommand runXmlCatalogCommand runInstallCatalogCommand runPwconvCommand runGrpconvCommand runRcUpdateCommand runUdevadmCommand runUpdateDesktopDatabaseCommand runSshKeygenCommand runInstallInfoCommand runDepmodCommand runDircolorsCommand runDbusUuidgenCommand runMakeCaCommand)
      Exceptions       = %w(
        @DisplayManagers-Main:Display-Manager-Init-1.1.2/deploy/runRcUpdateCommand
        @FileSystems-Main:E2fsprogs-1.47.0/install/runInstallInfoCommand
        @FileSystems-Main:E2fsprogs-1.47.1/deploy/runInstallInfoCommand
        @FileSystems-Main:E2fsprogs-1.47.3/deploy/runInstallInfoCommand
        @FileSystems-Main:Eudev-3.2.14/deploy/runRcUpdateCommand
        @FileSystems-Main:Eudev-3.2.14/install/runUdevadmCommand
        @FileSystems-Main:Lvm2-2.3.27/deploy/runRcUpdateCommand
        @FileSystems-Main:Lvm2-2.3.36/deploy/runRcUpdateCommand
        @GraphicsLibraries-Main:At-Spi2-Atk-2.38.0/install/runGlibCompileSchemasCommand
        @GraphicsLibraries-Main:Gdk-Pixbuf-2.42.10/install/runGdkPixbufQueryLoadersCommand
        @GraphicsLibraries-Main:Gdk-Pixbuf-2.42.12/install/runGdkPixbufQueryLoadersCommand
        @GraphicsLibraries-Main:Gdk-Pixbuf-2.44.4/install/runGdkPixbufQueryLoadersCommand
        @GraphicsLibraries-Main:Gsettings-Desktop-Schemas-44.0.0/install/runGlibCompileSchemasCommand
        @GraphicsLibraries-Main:Gsettings-Desktop-Schemas-47.1.0/install/runGlibCompileSchemasCommand
        @GraphicsLibraries-Main:Gsettings-Desktop-Schemas-49.1.0/install/runGlibCompileSchemasCommand
        @GraphicsLibraries-Main:Gtk-3.24.38/deploy/runGlibCompileSchemasCommand
        @GraphicsLibraries-Main:Gtk-3.24.38/deploy/runGtkQueryImmodules3Command
        @GraphicsLibraries-Main:Gtk-3.24.51/deploy/runGlibCompileSchemasCommand
        @GraphicsLibraries-Main:Gtk-3.24.51/deploy/runGtkQueryImmodules3Command
        @GraphicsLibraries-Main:Libvdpau-1.5.0/install/runGlibCompileSchemasCommand
        @MultimediaSoftwares-Main:Alsa-Utils-1.2.12/deploy/runRcUpdateCommand
        @MultimediaSoftwares-Main:Alsa-Utils-1.2.12/install/runAlsactlCommand
        @MultimediaSoftwares-Main:Alsa-Utils-1.2.14/deploy/runRcUpdateCommand
        @MultimediaSoftwares-Main:Alsa-Utils-1.2.14/install/runAlsactlCommand
        @MultimediaSoftwares-Main:Mpv-0.39.0/install/runGtkUpdateIconCacheCommand
        @MultimediaSoftwares-Main:Mpv-0.39.0/install/runUpdateDesktopDatabaseCommand
        @MultimediaSoftwares-Main:Mpv-0.40.0/install/runGtkUpdateIconCacheCommand
        @MultimediaSoftwares-Main:Mpv-0.40.0/install/runUpdateDesktopDatabaseCommand
        @MultimediaSoftwares-Main:Vlc-3.0.21/install/runGtkUpdateIconCacheCommand
        @MultimediaSoftwares-Main:Vlc-3.0.21/install/runUpdateDesktopDatabaseCommand
        @MultimediaSoftwares-Main:Vlc-3.0.22/install/runGtkUpdateIconCacheCommand
        @MultimediaSoftwares-Main:Vlc-3.0.22/install/runUpdateDesktopDatabaseCommand
        @NetworkingSoftwares-Main:Bluez-5.79.0/deploy/runRcUpdateCommand
        @NetworkingSoftwares-Main:Bluez-5.84.0/deploy/runRcUpdateCommand
        @NetworkingSoftwares-Main:Dhcpcd-10.1.0/deploy/runRcUpdateCommand
        @NetworkingSoftwares-Main:Dhcpcd-10.3.0/deploy/runRcUpdateCommand
        @NetworkingSoftwares-Main:Dnsmasq-2.90.0/deploy/runRcUpdateCommand
        @NetworkingSoftwares-Main:Dnsmasq-2.91.0/deploy/runRcUpdateCommand
        @NetworkingSoftwares-Main:NetworkManager-1.50.0/deploy/runRcUpdateCommand
        @NetworkingSoftwares-Main:NetworkManager-1.54.2/deploy/runRcUpdateCommand
        @NetworkingSoftwares-Main:Nordvpn-3.17.0/deploy/runRcUpdateCommand
        @NetworkingSoftwares-Main:Openssh-10.2.0/deploy/runRcUpdateCommand
        @NetworkingSoftwares-Main:Openssh-10.2.0/install/runSshKeygenCommand
        @NetworkingSoftwares-Main:Openssh-9.9.0-p1/deploy/runRcUpdateCommand
        @NetworkingSoftwares-Main:Openssh-9.9.0-p1/install/runSshKeygenCommand
        @NetworkingSoftwares-Main:Wpa-Supplicant-2.11.0/deploy/runRcUpdateCommand
        @NetworkingSoftwares-Main:Wpa-Supplicant-2.11.0/install/runUpdateDesktopDatabaseCommand
        @OfficeSoftwares-Main:Libreoffice-24.8.4-r2/install/runUpdateDesktopDatabaseCommand
        @OfficeSoftwares-Main:Libreoffice-25.8.3-r2/install/runUpdateDesktopDatabaseCommand
        @SecuritySoftwares-Main:Cryptsetup-2.7.5/deploy/runRcUpdateCommand
        @SecuritySoftwares-Main:Cryptsetup-2.8.1/deploy/runRcUpdateCommand
        @SecuritySoftwares-Main:Make-Ca-1.16.0/prepareInstallation/runMakeCaCommand
        @SecuritySoftwares-Main:Make-Ca-1.16.1/prepareInstallation/runMakeCaCommand
        @SecuritySoftwares-Main:Nessus-10.8.4/deploy/runRcUpdateCommand
        @SecuritySoftwares-Main:Shadow-4.16.0/deploy/runGrpconvCommand
        @SecuritySoftwares-Main:Shadow-4.16.0/deploy/runPwconvCommand
        @SecuritySoftwares-Main:Shadow-4.18.0/deploy/runGrpconvCommand
        @SecuritySoftwares-Main:Shadow-4.18.0/deploy/runPwconvCommand
        @Sgml-Main:Docbook-4.5.0/install/runInstallCatalogCommand
        @Sgml-Main:Sgml-Common-0.6.3/install/runInstallCatalogCommand
        @Shells-Main:Bash-5.2.37/deploy/runDircolorsCommand
        @Shells-Main:Bash-5.3.0/deploy/runDircolorsCommand
        @SystemBase-Main:ChrootBase-0.2.0/deploy/recordHandleChroot
        @SystemBase-Main:SystemBase-0.2.0/deploy/prepareChrootFileSystem
        @SystemBase-Main:SystemBase-0.2.0/deploy/recordCrossToolchainAsFullyBuilt
        @Utilities-Main:Acpid-2.0.34/deploy/runRcUpdateCommand
        @Utilities-Main:Chrony-4.6.1/deploy/runRcUpdateCommand
        @Utilities-Main:Chrony-4.8.0/deploy/runRcUpdateCommand
        @Utilities-Main:Cronie-1.7.2/deploy/runRcUpdateCommand
        @Utilities-Main:Cups-2.4.11/deploy/runRcUpdateCommand
        @Utilities-Main:Cups-2.4.14/deploy/runRcUpdateCommand
        @Utilities-Main:Dbus-1.15.12/deploy/runRcUpdateCommand
        @Utilities-Main:Dbus-1.15.12/install/runDbusUuidgenCommand
        @Utilities-Main:Dbus-1.16.2/deploy/runRcUpdateCommand
        @Utilities-Main:Dbus-1.16.2/install/runDbusUuidgenCommand
        @Utilities-Main:Elogind-255.17.0/deploy/runRcUpdateCommand
        @Utilities-Main:Elogind-255.22.0/deploy/runRcUpdateCommand
        @Utilities-Main:Power-Profiles-Daemon-0.23.0/deploy/runRcUpdateCommand
        @Utilities-Main:Power-Profiles-Daemon-0.30.0/deploy/runRcUpdateCommand
        @Utilities-Main:Seatd-0.9.1/deploy/runRcUpdateCommand
        @Utilities-Main:Sysklogd-2.7.1/deploy/runRcUpdateCommand
        @Utilities-Main:Sysklogd-2.7.2/deploy/runRcUpdateCommand
        @Utilities-Main:Tlp-1.7.0/deploy/runRcUpdateCommand
        @Utilities-Main:Tlp-1.8.0/deploy/runRcUpdateCommand
        @VirtualizationSoftwares-Main:VirtualBox-7.1.4/install/runDepmodCommand
        @VirtualizationSoftwares-Main:VirtualBox-7.2.4/install/runDepmodCommand
        @Xml-Main:Docbook-Xml-4.5.0/install/runXmlCatalogCommand
        @Xml-Main:Docbook-Xsl-Nons-1.79.2/install/runXmlCatalogCommand
      ).to_set
      API              = (Build + Files + Package + Paths + Settings).to_set
      Values           = %w(+ - * / // % ** == != < <= > >= <=> =~ !~ & | ^ << >> [] []? []= each each_with_index map select reject find any? all? includes? empty? size first last push join split strip lchop rchop starts_with? ends_with? index rindex sub gsub downcase upcase to_s to_i)
      Variables        = %w(@buildDirectory @buildDirectoryNames @mainSourceDirectoryName)
      ConstantsPattern = /\A[A-Z][A-Za-z0-9_]*\z/
      Helper           = /\Ahelper[A-Z][a-zA-Z0-9_]*[!?]?\z/
      ParentCall       = "super"
      Propagate        = "ISM::Error.propagate"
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
        "prepare" => %w(runAutoconfCommand runAutoreconfCommand runConfigureCommand runMakeCommand runPerlMakefileCommand),
        "configure" => %w(getLocalToolOutput runAutoconfCommand runAutoreconfCommand runConfigureCommand runCmakeCommand runMesonCommand runQmakeCommand runLocalTool runPythonCommand),
        "build" => %w(localToolPath runCargoCommand runCmakeCommand runCrystalCommand runGccCommand runLocalTool runMakeCommand runMakeinfoCommand runMesonCommand runNinjaCommand runPerlMakefileCommand runPythonCommand runXargoCommand),
        "prepareInstallation" => %w(runCmakeCommand runGunzipCommand runLocalTool runMakeCommand runMesonCommand runNinjaCommand runPythonCommand),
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
