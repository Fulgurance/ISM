module ISM::Component
  module Managed
    module Default
      LocaleSuffix     = ".UTF-8"
      UTF8             = "UTF-8"
      Encoding         = "-f"
      Input            = "-i"
      NoArchive        = "--no-archive"
      LanguageVariable = "LANG"
      SystemScope      = "system"
      Generator        = "localedef"
      GeneratorField   = "LOCALEGENERATOR"
      Library          = "Component:C-Library"
      LocaleCategory   = "LC_CTYPE"
      LocaleOverride   = /\A[ \t]*(?:export[ \t]+)?LC_ALL[ \t]*=/
      OverrideError    = "Resolve the global LC_ALL override in %s before applying Language"
      LocaleFile       = "/etc/locale.conf"
      TimeFile         = "/etc/localtime"
      ZoneDirectory    = "usr/share/zoneinfo"
      Language         = "Component:Language"
      Timezone         = "Component:Timezone"
      Architecture     = "Component:Architecture"
      Supported        = {Language => LocaleFile, Timezone => TimeFile}

      ZoneCatalogue     = "Timezones.inf"
      LocaleCatalogue   = "Locales.inf"
      Record            = "InstalledFiles.inf"
      Directory         = "components"
      PlanPrefix        = "plan-"
      TimezoneMagic     = "TZif"
      LocaleTool        = "/usr/bin/localedef"
      LocaleDirectory   = "usr/lib/locale"
      DefaultLocale     = "C.UTF-8"
      Target            = "x86_64"
      LanguageRole      = "Language"
      ArchitectureRole  = "Architecture"
      TimezoneRole      = "Timezone"
      Catalogues        = {LanguageRole => LocaleCatalogue, TimezoneRole => ZoneCatalogue}
      Roles             = [ArchitectureRole, LanguageRole, TimezoneRole, Storage::Default::Role]
      ZonePattern       = /\A[A-Za-z0-9_+-]+(\/[A-Za-z0-9_+-]+)*\z/
      LocalePattern     = /\A[a-zA-Z0-9_]+\.UTF-8(@[a-zA-Z0-9]+)?\z/
      LocaleEnvironment = {"LC_ALL" => "C"}
      TimezoneInvalid   = "Invalid timezone catalogue"
      LocaleInvalid     = "Invalid locale catalogue"
      InvalidTarget     = "Only 64Bits is supported for X86"
      NoGenerator       = "The selected C library has no locale generator. Select C-UTF-8."
      LocaleVerify      = "Language verification failed"
      ZoneVerify        = "Timezone verification failed"
    end
  end
end
