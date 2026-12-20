![ISM — Ingenius System Manager. Build Linux from source.](Documentation/README/ISM.png)

[Installation guide](https://github.com/Fulgurance/ISM/wiki/Guide) · [Build workflow](https://github.com/Fulgurance/ISM/actions/workflows/crystal.yml) · [Report an issue](https://github.com/Fulgurance/ISM/issues) · [GPL-3.0](LICENSE)

**Build a Linux system from source, from the first compiler to the desktop.** With Ingenius System Manager (ISM), you choose the pieces of your system and inspect how they fit together before you build.

> [!WARNING]
> ISM is in development. Test it in a disposable virtual machine. It is not ready for production.

| What do you want to do? | Where to start |
| --- | --- |
| Choose a C library, filesystem tools or a desktop | [System components](#configure-your-system-component-by-component) |
| See what a build requires and why | [Dependency planning](#watch-the-installation-plan-take-shape) and [precompiled graphs](#precompiled-dependency-graphs) |
| Decide which vulnerabilities should stop a build | [Security policy](#decide-how-to-handle-vulnerabilities) |
| Retry a failed installation without recompiling | [Build checkpoints](#build-checkpoints) |
| Find and change a setting without hunting for its file | [Unified configuration](#unified-configuration) |
| Change a dependency without editing a port | [Local dependency rules](#local-dependency-rules) |
| Inspect file permissions or kernel requirements | [Security maps](#inspect-file-ownership-and-permissions) and [kernel settings](#build-the-kernel-your-software-needs) |
| Decide what stays during cleanup | [Favourites and temporary installations](#favourites-and-temporary-installations) |

Start with the [installation guide](https://github.com/Fulgurance/ISM/wiki/Guide) for the complete build sequence. The examples below illustrate individual operations. Available versions and options depend on your ports.

[Watch the original 40-second walkthrough](Documentation/README/Walkthrough.gif) · This earlier recording shows component selection and a simplified Python build. The security prompt has since changed.

## Configure your system component by component

Want a Plasma desktop with KWin and SDDM? Choose each one separately. You can change the login screen while keeping your desktop, window manager and storage tools. Each component collects related choices and tells ISM which software to include when it resolves that part of the system.

Start by reviewing your selections.

```sh
ism system component show
ism system component Architecture select X86
ism system component Kernel select Linux-Kernel-Sources
ism system component C-Library select Glibc
ism system component Init select Openrc
ism system component Shell activate Bash
ism system component Bootloader select Grub
```

![Component selections including Glibc, OpenRC, Btrfs tools, LVM2, Bash, Plasma, KWin and SDDM.](Documentation/README/Components.png)

Each component lists its available providers. The selected providers are marked with `(selected)`.

The list also gives you a way to check your changes. Run the same command again after activating an option to see it alongside the rest of your system.



## From storage to the login screen

For a Plasma system, choose the storage utilities, graphical server, desktop, window manager and login screen independently. You can revisit one choice at a time as your system evolves.

### Choose the tools that belong on your system

You can enable several options in one component. For example, select both Btrfs tools and logical volume management. These commands change the software selection and leave your partitions untouched.

```sh
ism system component FileSystem activate Btrfs-Progs
ism system component FileSystem activate Lvm2
```

### Choose the desktop one layer at a time

```sh
ism system component GraphicalServer activate Wayland-Protocols
ism system component GraphicalServer activate Xwayland
ism system component DesktopEnvironment activate Plasma-Desktop
ism system component WindowManager activate Kwin
ism system component DisplayManager activate Sddm
```

Wayland-Protocols supplies additional Wayland protocol definitions. Xwayland supports X11 applications in a Wayland session. If you no longer need that option, remove just that request with the CLI’s `deactivate` command.

```sh
ism system component GraphicalServer deactivate Xwayland
```

### Choose a provider once

Some choices affect several recipes. Select a C library and ISM can use that decision wherever another component needs a particular implementation.

```sh
ism system component C-Library show
ism system implementation Argp show
```

| Required functionality | With Glibc | With Musl |
| --- | --- | --- |
| Argument parsing | Glibc | Argp-Standalone |
| File tree traversal | Glibc | Musl-Fts |
| Obstack allocation | Glibc | Musl-Obstack |

## Explore ports and software

Each port has a mandatory root `Information.inf` declaring its name, description and type. Open the component and implementation ports alongside the software ports. Software recipes live in `Name/Version/`, while each component or implementation uses `Name/Information.inf`. The catalogue checks directory names exactly. Local Git repositories must contain these changes in the checked-out commit.

A software port is a collection of recipes. Each recipe tells ISM where to find the source, how to build it and what it requires. You can open a remote repository or a local directory.

```sh
ism port open https://github.com/Fulgurance/ProgrammingLanguages-Main
ism port synchronize
ism software search python
```

Verify a new signing key before accepting it. Open the other ports your system needs before calculating dependencies.

![Python search results showing the port, versions, architecture, build options and local patches.](Documentation/README/Search.png)

### Build with the selected tools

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

## Watch the installation plan take shape

The Python 3.13.0 recipe requires Zlib. Enabling its Sqlite option adds a requirement for SQLite 3.42.0 or later.

```sh
ism software Python-3.13.0 enableoption Sqlite
ism software install Python-3.13.0
```

![Selected Python dependencies. Zlib 1.2.13 or later is required. SQLite 3.42.0 or later is added when Sqlite is enabled.](Documentation/README/PythonDependencies.png)

During calculation, ISM shows elapsed time, the current software and the work remaining. The pending count can increase as ISM discovers more requirements. It also checks installed options, conflicting requirements and security advisories before ordering the build.

Review the installation plan before confirming. When you explicitly request a different version, you can choose which installed release to replace or keep an additional version if their files can coexist.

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

![Interactive warning for Python and Musl showing severity, patch status, corrected releases and a yellow confirmation question.](Documentation/README/SecurityWarning.png)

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

![ISM browses SDDM settings, changes and resets OpenSSH MaxAuthTries, and creates a Wget configuration file.](Documentation/README/Configuration.gif)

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

## How ports describe configuration files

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

![Python security map showing default ownership, file and directory modes, and executable path patterns.](Documentation/README/SecurityMap.png)

In this map, regular files default to `0644`. Only the owner can write, and nobody gets execute permission. Files matching `/usr/lib/python/*/bin/*` receive `0755` so everyone can run them.

ISM checks staged files for ownership conflicts. It records installed paths and SHA-512 checksums. For symbolic links, the checksum covers the link text. When a shared library changes, ISM can plan rebuilds, retain libraries still in use by dependent software and identify running processes that need a restart.

## Build the kernel your software needs

Recipes can require a feature built into the kernel, a loadable module or a specific value. ISM combines these requirements and checks them against the selected kernel’s Kconfig rules.

```sh
ism system kernel search CONFIG_USB_XHCI_HCD
```

Search a symbol to see its current value, supported states and description. When you change a setting, ISM checks whether installed software still has the features it requires. With automatic builds enabled and the sources and saved configuration available, ISM can rebuild the selected kernel after installation.

## Favourites and temporary installations

A normal installation adds the software you explicitly request to your favourites. If you only need a tool temporarily, install it without adding a favourite. Existing group memberships stay intact.

```sh
ism software installtemporary Python
ism settings favourites show
```

Decided to keep Python? Add it to a group. ISM creates the group on first use.

```sh
ism settings favourites add Python Development
ism settings favourites showGroup Development
```

Removing Python from that group leaves it installed. Omit the group from `remove` to remove it from all groups. Review the cleanup plan before confirming. ISM keeps software that another favourite still needs.

```sh
ism settings favourites remove Python Development
ism software clean
```

## Maintain the system

| Command | Purpose |
| --- | --- |
| `ism security audit` | Check installed versions against advisories from your ports. |
| `ism software update` | Review available updates and rebuilds. |
| `ism software blacklist Python-3.13.0` | Exclude a release from future installation plans. |
| `ism software showpatches Python` | Inspect available patches for Python. |
| `ism settings system` | Explore settings for the system. |
| `ism settings chroot` | Configure the target independently, including build flags, parallel jobs and security policy. |

Run `ism` to list commands. For usage and examples, put `help` before the command you want to explore.

```sh
ism help software search
ism help system kernel search
```
