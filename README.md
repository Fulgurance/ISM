![ISM — Ingenius System Manager. Build Linux from source.](https://raw.githubusercontent.com/Fulgurance/ISM/master/Documentation/README/ISM.png)

# ISM · Ingenius System Manager

[Installation guide](https://github.com/Fulgurance/ISM/wiki/Guide) · [Build workflow](https://github.com/Fulgurance/ISM/actions/workflows/crystal.yml) · [Report an issue](https://github.com/Fulgurance/ISM/issues) · [GPL-3.0](LICENSE)

**Build a Linux system from source, from the first compiler to the desktop.** Choose your C library, kernel, init system and desktop. ISM works out which packages can satisfy those choices, shows what will change and asks before starting the build.

> [!WARNING]
> ISM is under active development. Use a disposable virtual machine for testing. Follow the [installation guide](https://github.com/Fulgurance/ISM/wiki/Guide) to prepare a fresh target and open the ports before trying these examples.

## How ISM builds your system

Suppose you want to add Btrfs tools to an existing desktop. You can make the selection, compare it with the last applied configuration and then apply it.

```sh
ism component FileSystem activate Btrfs-Progs
ism plan show
ism plan resolve
```

The first command saves a choice. The second shows the pending change. The third calculates the packages and kernel features required, then asks for confirmation. Your partitions stay untouched.

| Concept | What it means | Example |
| --- | --- | --- |
| **[Component](#components)** | A system choice you control | Select Glibc for `C-Library` or activate several filesystem tools. |
| **[Implementation](#implementations)** | A capability that software requires | A recipe asks for `Argp`. ISM finds a compatible provider. |
| **[Plan](#the-system-plan)** | The difference between your selections and the last applied configuration | Review a pending Btrfs activation and apply it. |
| **[Software](#individual-software)** | A package you can install, configure or update directly | Install Firefox or rebuild a particular version of GCC. |

[Build checkpoints](#build-checkpoints) · [Security policy](#decide-how-to-handle-vulnerabilities) · [Unified configuration](#unified-configuration) · [Kernel settings](#build-the-kernel-your-software-needs) · [Maintenance](#maintain-the-system)

## Components

Start with `ism component show` to see the available components. Inspect a single one with `ism component C-Library show`. Its descriptor defines how many choices are allowed and which requirements apply.

### Select one provider

On a fresh x86-64 target, these commands choose the architecture, kernel sources, C library, init system and bootloader.

```sh
ism component Architecture select X86
ism component Kernel select Linux-Kernel-Sources
ism component C-Library select Glibc
ism component Init select Openrc
ism component Bootloader select Grub
```

Choose the C library before building the system. ISM prevents a direct switch between Glibc and Musl on an installed system because existing binaries depend on their runtime and dynamic linker.

### Activate several providers

A system can use multiple shells or filesystem tools. You can also choose the desktop, window manager and login screen independently.

```sh
ism component Shell activate Bash
ism component FileSystem activate E2fsprogs
ism component FileSystem activate Btrfs-Progs
ism component GraphicalServer activate Wayland-Protocols
ism component GraphicalServer activate Xwayland
ism component DesktopEnvironment activate Plasma-Desktop
ism component WindowManager activate Kwin
ism component DisplayManager activate Display-Manager-Init
ism component DisplayManager activate Sddm
```

Use `ism component GraphicalServer deactivate Xwayland` to withdraw that selection. Another package may still require Xwayland. Review unused packages separately with `ism plan clean`.

### Choose a default locale and time zone

```sh
ism component Language search english
ism component Language select English/UK
ism component Language activate French/France
ism component Timezone search europe/p
ism component Timezone select Europe/Paris
```

Use `-s` for `show`, `-se` for `search` and `-sel` for `select`. Search requires a term. Language and timezone names are case-insensitive. The default encoding is UTF-8, so `english/uk` and `English/UK-UTF-8` select the same locale. Use `ism component Language show` to check your selections.

Here, British English is the default, French is also available, and the clock follows Paris time. The Language and Timezone components manage `/etc/locale.conf` and `/etc/localtime`. ISM tracks ownership so an unrelated package cannot silently replace those files.

## Implementations

A component answers **“What do I want my system to use?”** An implementation answers **“What functionality does this package need?”**

Consider Libelf. Its recipe always requires Zlib. When you choose Musl, it also asks for three capabilities.

```text
DEPENDENCIES
    @BaseLibraries-Main:Zlib>=1.2.13

    C-Library = Musl ?
        Implementation:Argp
        Implementation:Fts
        Implementation:Obstack
```

Glibc already supplies those functions. On a Musl system, ISM can use separate libraries. The recipe expresses each requirement once, and the resolver looks up the providers.

| Capability | Purpose | With Glibc | With Musl |
| --- | --- | --- | --- |
| `Argp` | Parse command-line arguments | Glibc | Argp-Standalone |
| `Fts` | Traverse file trees | Glibc | Musl-Fts |
| `Obstack` | Allocate groups of objects | Glibc | Musl-Obstack |

```sh
ism implementation show
ism implementation Argp show
ism implementation Linux-Api-Headers show
```

Kernel headers are another example. The `Kernel` component selects the kernel sources to build. A package can independently require `Implementation:Linux-Api-Headers>=5.4.0`. This lets ISM distinguish the headers used to compile software from the kernel currently running.

### How a port declares both roles

This excerpt from Glibc's `Information.inf` shows how a single package can fulfil several requirements.

```text
COMPONENTS
    name: C-Library

PROVIDES
    name: Argp
    name: Fts
    name: Obstack
```

A consumer can use `Component:C-Library` to depend on the selected C library. For a capability such as argument parsing, it can request `Implementation:Argp`. A reference to a multi-selection component such as `Component:FileSystem` would be ambiguous. The system plan collects the activated providers.

## The system plan

The plan takes the place of the former `SystemConfiguration` package. ISM tracks your desired choices separately from the last configuration it applied. Components contribute requirements, while the actual software appears in the installation list.

| Command | When to use it |
| --- | --- |
| `ism plan show` | Inspect selections, explicitly requested software and pending changes. |
| `ism plan resolve` | Build the selected system or apply structural changes. Reuse compatible installed providers where possible. |
| `ism plan update` | Apply the plan and check installed software for updates and rebuilds. |
| `ism plan clean` | Review software no longer required and confirm removals separately. |

For example, after adding Btrfs tools, part of `ism plan show` might look like this.

```text
  System configuration

    FileSystem              E2fsprogs
                          + Btrfs-Progs

    Status                  Pending changes

    Run ism plan resolve to apply the changes.
```

A green `+` marks an addition and a red `-` marks a withdrawal. **Missing selections** means a mandatory choice is incomplete. **Up to date** means the component selections match the applied configuration. To check for newer software releases, synchronise the ports and run `ism plan update`.

### What happens to a direct request?

Suppose you enable Btrfs support in Udisks while the filesystem change is pending. If that change affects the installation, ISM explains the dependency and asks you to resolve the plan first. An unrelated request such as installing Nano can still proceed.

## Individual software

Use `ism software` for immediate package operations. Each installation request has its own dependency calculation and confirmation.

```sh
ism software search Firefox
ism software install Firefox
ism software update Firefox
ism software rebuild Firefox
```

An ordinary installation records your explicit request. A temporary installation leaves the permanent request list unchanged.

```sh
ism software installtemporary Nano
ism plan show
ism plan clean
```

Cleanup considers explicit requests, selected component providers and the dependencies they still need. Review the proposed removals before confirming.

## Explore ports and software

Each port has a mandatory root `Information.inf` declaring its name, description and type. Open the component and implementation ports alongside the software ports. Software recipes live in `Name/Version/`, while each component or implementation uses `Name/Information.inf`. The catalogue checks directory names exactly. Local Git repositories must contain these changes in the checked-out commit.

A software port is a collection of recipes. A dependency-only virtual package can omit `Installer.cr`. Each recipe tells ISM where to find the source, how to build it and what it requires. You can open a remote repository or a local directory.

```sh
ism port open https://github.com/Fulgurance/ProgrammingLanguages-Main
ism port synchronize
ism software search python
```

Verify a new signing key before accepting it. Open the other ports your system needs before calculating dependencies.

![Python search results showing the port, versions, architecture, build options and local patches.](https://raw.githubusercontent.com/Fulgurance/ISM/master/Documentation/README/Search.png)

### Build environments

ISM separates the environment used to compile software from the settings users inherit at login. The Architecture component supplies build flags such as `CFLAGS` and `CXXFLAGS`. The Language component sets `LANG` for the target and uses `LC_ALL=C` during builds.


A dependency can supply build variables through `PROVIDEDENVIRONMENT` in its recipe. For example, Python 3.13.0 supplies `PYTHON` as `/usr/lib/python/3.13.0/bin/python3.13` and adds its own directory to `PKG_CONFIG_PATH`. A dependent installer can use the selected interpreter even when several versions are installed.

### Set compiler flags for a single release

Inspect the build environment, then override one variable for one version. Other versions keep their existing settings.

```sh
ism software Python showbuildenvironment
ism software Python-3.13.0 setbuildvariable CFLAGS "-O2 -pipe"
ism software Python-3.13.0 showbuildenvironment
```

Use `ism software Python-3.13.0 unsetbuildvariable CFLAGS` to inherit the software or target setting again. Explicit installer settings take priority.

If a build fails, look for a reminder about local changes alongside the error. An added dependency, a local patch or a compiler flag can affect the result. The reminder gives you a starting point for troubleshooting.

## How ISM calculates dependencies

The Python 3.13.0 recipe requires Zlib. Enabling its Sqlite option adds a requirement for SQLite 3.42.0 or later.

```sh
ism software Python-3.13.0 enableoption Sqlite
ism software install Python-3.13.0
```

![Selected Python dependencies. Zlib 1.2.13 or later is required. SQLite 3.42.0 or later is added when Sqlite is enabled.](https://raw.githubusercontent.com/Fulgurance/ISM/master/Documentation/README/PythonDependencies.png)

During calculation, ISM shows elapsed time, the current software and the work remaining. The pending count can increase as ISM discovers more requirements. It also checks installed options, conflicting requirements and security advisories before ordering the build.

If two packages need each other, ISM first looks for a compatible installed provider. Where an optional feature can safely break the cycle, ISM can build a reduced version, build its dependency and then complete the original package. Consumers that require the feature must wait for the completed version.

### Installing multiple versions

A recipe can declare `MULTIPLEVERSIONS` to allow one release per major version, one per minor series or multiple full versions. For example, Python declares `minor`, so Python 3.12 and 3.13 can coexist. Without this declaration, ISM allows a single release. Filesystem ownership checks still apply.

### Precompiled dependency graphs

Port maintainers can ship a single indexed `DependencyGraph.inf` beside a version’s `Information.inf`. ISM reads the index first and looks up candidate versions as the build needs them. A recipe can include branches for optional features and build passes without forcing every installation to load them all.

Suppose a port adds a newer SQLite release. When the candidate list for SQLite no longer matches, ISM resolves that requirement from the current catalogue. Other valid branches can still be used. A missing or unreadable graph does not prevent you from opening a port or calculating dependencies.

From the root of a local programming tools port, generate a graph for one GCC recipe.

```sh
ism tools compiledependencies ./Gcc/15.2.0 ./Gcc/15.2.0/DependencyGraph.inf
```

To inspect the result elsewhere, supply an existing output directory or a file path. You can also select a version from an open port.

```sh
ism tools compiledependencies @ProgrammingTools-Main:Gcc-15.2.0 /tmp
```

The index lets ISM reuse version lookups within a plan. ISM still evaluates your local choices and security policy for each plan.

## Local dependency rules

If a recipe misses a build requirement, you can add it locally and keep the change across port synchronizations. For example, these commands add a requirement for one ICU release, inspect it and then undo the change.

```sh
ism software Icu-78.1.0 adddependency '@BaseLibraries-Main:Brotli>=1.0.0'
ism software Icu-78.1.0 showadditionaldependencies
ism software Icu-78.1.0 removedependency Brotli
```

Omit the version to apply a rule to all releases. Removing your rule leaves installed software in place.

You can also exclude a mandatory dependency for one recipe. This can break the build or the installed program. Other packages can still require that dependency. Restore it at the same scope where you excluded it.

```sh
ism software Libreoffice-25.8.3-r2 excludedependency Postgresql
ism software Libreoffice-25.8.3-r2 showexcludeddependencies
ism software Libreoffice-25.8.3-r2 restoredependency Postgresql
```

## Build checkpoints

Imagine GCC finishes compiling, then a command fails while preparing the files for installation. Fix the problem and repeat the original command.

```sh
ism software install Gcc
```

ISM checks the saved build against the current recipe, options, dependencies, patches, sources and environment. If the build is still valid, ISM verifies the sources again, restores the completed build and prepares a fresh staging directory. A change to an earlier compilation step triggers a rebuild.

To force a fresh build for GCC, use the following command. Dependencies can still resume, and ISM can save a new checkpoint.

```sh
ism software installwithoutcheckpoint Gcc
```

Checkpoints need temporary space under `/var/ism/installationcheckpoints/` on the target. ISM discards the snapshot before installing files into the system. It cannot resume a half-finished compilation or roll back a partial installation.

## Decide how to handle vulnerabilities

ISM checks advisories supplied by your ports. A dependency can trigger a warning even when it is already installed and the plan would reuse it.

```sh
ism software Python-3.13.0 showvulnerabilities
```

![Interactive warning for Python and Musl showing severity, patch status, corrected releases and a yellow confirmation question.](https://raw.githubusercontent.com/Fulgurance/ISM/master/Documentation/README/SecurityWarning.png)

*This test plan simulates missing Musl patches. The warning groups findings by package. Answering yes approves only this plan.*

**Severity** rates the issue. **Status** tells you whether the selected release still needs a fix. The **minimum severity** sets the threshold for action, from low through medium and high to critical. The **policy** determines what happens next.

| Policy | What happens |
| --- | --- |
| `interactive` | ISM asks whether to continue. Declining stops the whole plan. Without an interactive terminal, ISM refuses the plan. |
| `strict` | ISM refuses the plan before compilation. |
| `permissive` | ISM warns and allows the plan to continue. |
| `disabled` | ISM skips the advisory check. |

For example, to block unresolved high and critical findings on the system, use the following settings.

```sh
ism settings system setsecurityseverity high
ism settings system setsecuritypolicy strict
```

Use `ism settings chroot` to explore the corresponding target settings. A flexible version request lets ISM look for a corrected release. An exact request keeps the specified version.

## Unified configuration

How many authentication attempts should OpenSSH allow per connection? Search for the setting, check its current value and change it from the same interface you use for other installed software. ISM locates the file and validates the value against the port’s rules.

![ISM browses SDDM settings, changes and resets OpenSSH MaxAuthTries, and creates a Wget configuration file.](https://raw.githubusercontent.com/Fulgurance/ISM/master/Documentation/README/Configuration.gif)

```sh
ism software Openssh searchconfiguration MaxAuthTries
ism software Openssh setconfiguration MaxAuthTries 5
ism software Openssh searchconfiguration MaxAuthTries
ism software Openssh resetconfiguration MaxAuthTries
```

The OpenSSH descriptor requires an integer of at least one. Resetting restores the declared default of six. Where no default is declared, reset removes the explicit value.

```sh
ism software Openssh showconfiguration
ism software Openssh editconfiguration
```

Search matches keywords and descriptions. For a setting such as `Port`, select the server or client when prompted. The interactive editor supports Tab completion and previews changes before saving. Enter secrets only at the hidden prompt.

ISM saves the version’s `Configuration.inf` and security map at installation. Reinstall older packages if they lack the descriptor. When the provider permits a new file, ISM records it as belonging to the package. Resetting its last setting removes the generated file only if no other content remains. Review your changes before reloading the service.

### How ports describe configuration files

Use one record per file in `Configuration.inf`. ISM understands four formats. Use `directive` for space-separated directives, `keyvalue` for pairs separated by `=`, `ini` for named sections and `assignment` for literal shell assignments.

```text
FILES
    path: /etc/example.conf
    description: Server settings
    format: directive
    separator: space
    comments:
        #
    caseSensitive: false
    scopes:
        keyword: Match
        termination: nextScope
        editable: false
    includes:
        keyword: Include
    entries:
        keyword: Port
        description: Listening port
        type: port
```

In this example ISM inserts a new global setting before the first `Match`. Set `firstValueWins: true` when a new global could shadow a conditional value. List any include directives under `includes` to stop edits when another file could affect the result. ISM never executes descriptor code or follows includes.

For paired tags use `blocks` with `opening: <`, `closing: >`, `termination: </` and an optional list of `names`. For INI groups use `opening: {` and `closing: }`. Use `nested: true` for nested groups and keep `editable: false`. Only one block style per file is supported. INI section matching uses `sectionCaseSensitive` independently of keyword matching.

Use `flags: true` for standalone switches and `allowEquals: true` for directives that also accept an equals sign. For a repeated shell list, declare `quotation: double` on the file and `type: list`, `operator: +=`, `separator: space`, `padding: true` and `multiple: true` on the entry. Each option goes on its own line.

### Editing structured configuration files

Search and edit work on declared global settings. ISM leaves OpenSSH Host and Match blocks, CUPS location and policy blocks, Kerberos realm definitions and syslog routing rules intact. When an SSH client setting already appears inside a conditional block, ISM refuses to insert a new global value that could take precedence. Files with unsupported includes or ambiguous syntax require manual editing.

For a standalone flag such as Chrony's `rtcsync`, setting `true` adds the directive and `false` removes it. For Dracut list additions such as `add_drivers`, enter the module names separated by spaces. ISM preserves the `+=` operator and adds surrounding spaces. When multiple occurrences exist, choose which one to change or add another.

## Inspect file ownership and permissions

A security map sets the default owner, group and permissions for files and directories. Individual paths and wildcard patterns describe exceptions.

```sh
ism software Python showsecuritymap
```

![Python security map showing default ownership, file and directory modes, and executable path patterns.](https://raw.githubusercontent.com/Fulgurance/ISM/master/Documentation/README/SecurityMap.png)

In this map, regular files default to `0644`. Only the owner can write, and nobody gets execute permission. Files matching `/usr/lib/python/*/bin/*` receive `0755` so everyone can run them.

ISM checks staged files for ownership conflicts. It records installed paths and SHA-512 checksums. For symbolic links, the checksum covers the link text. When a shared library changes, ISM can plan rebuilds, retain libraries still in use by dependent software and identify running processes that need a restart.

### Selective stripping

A port can declare which binaries to strip in the `STRIPPING` section of `Information.inf`. The GRUB recipe includes command-line tools while excluding its modules and boot files.

```text
STRIPPING
    include:
        /usr/bin/grub-*
        /usr/sbin/grub-*
    exclude:
        /usr/lib/grub/**
        /boot/grub/**
```

## Build the kernel your software needs

Recipes can require a feature built into the kernel, a loadable module or a specific value. ISM combines these requirements and checks them against the selected kernel’s Kconfig rules.

```sh
ism kernel search CONFIG_USB_XHCI_HCD
```

Search a symbol to see its current value, supported states and description. When you change a setting, ISM checks whether installed software still has the features it requires. With automatic builds enabled and the sources and saved configuration available, ISM can rebuild the selected kernel after installation.

ISM installs versioned images, module trees, system maps and configurations. Check your bootloader entry and any required initramfs before restarting. When ISM reuses an approved kernel symbol replacement, it reports that decision.

## Maintain the system

| Command | Purpose |
| --- | --- |
| `ism security audit` | Check installed versions against advisories from your ports. |
| `ism software update Firefox` | Update an individual application and its requirements. |
| `ism software blacklist Python-3.13.0` | Exclude a release from future installation plans. |
| `ism software showpatches Python` | Inspect available patches for Python. |
| `ism settings system` | Explore settings for the system. |
| `ism settings chroot` | Configure the target independently, including build flags, parallel jobs and security policy. |

Run `ism` to list commands. For usage and examples, put `help` before the command you want to explore.

```sh
ism help software search
ism help kernel search
```
