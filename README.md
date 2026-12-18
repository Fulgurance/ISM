![ISM — Ingenius System Manager. Build Linux from source.](Documentation/README/ISM.png)

[Installation guide](https://github.com/Fulgurance/ISM/wiki/Guide) · [Build workflow](https://github.com/Fulgurance/ISM/actions/workflows/crystal.yml) · [Report an issue](https://github.com/Fulgurance/ISM/issues) · [GPL-3.0](LICENSE)

**ISM builds and manages a Linux system from source, from the cross-toolchain to the desktop.** Choose the components of your system, inspect what each choice adds, and review security advisories before compilation starts.

> [!WARNING]
> ISM is in development. Use a disposable virtual machine for testing. It is not ready for production.

[Components](#configure-your-system-component-by-component) · [Ports](#explore-ports-and-software) · [Dependencies](#watch-the-installation-plan-take-shape) · [Security](#decide-how-to-handle-vulnerabilities) · [Permissions](#inspect-file-ownership-and-permissions) · [Kernel](#build-the-kernel-your-software-needs)

## Configure your system component by component

Want a Plasma desktop with KWin and SDDM? Choose each one separately. You can change the login screen while keeping your desktop, window manager and storage tools. Each component collects related choices and tells ISM which software to include when it resolves that part of the system.

![ISM selects Glibc, storage tools and desktop components, calculates Python dependencies and stops after the user declines a critical vulnerability warning.](Documentation/README/Walkthrough.gif)

*This 40-second walkthrough uses ISM terminal output from a test system. The Python example uses a reduced dependency tree and slower playback so you can follow each step.*

Start by reviewing your selections.

```sh
ism system component list
```

![Component selections including Glibc, OpenRC, Btrfs tools, LVM2, Bash, Plasma, KWin and SDDM.](Documentation/README/Components.png)

Green values show active options and selected providers. A component marked `none` can still have requirements in its recipe.

### Choose the tools that belong on your system

You can enable several options in one component. For example, select both Btrfs tools and logical volume management. These commands change the software selection and leave your partitions untouched.

```sh
ism system component FileSystem activate Btrfs-Progs
ism system component FileSystem activate Lvm2
```

### Choose the desktop one layer at a time

```sh
ism system component GraphicalServer activate Wayland
ism system component GraphicalServer activate Xwayland
ism system component DesktopEnvironment activate Plasma-Desktop
ism system component WindowManager activate Kwin
ism system component DisplayManager activate Sddm
```

The Wayland option requests Wayland-Protocols. Xwayland supports X11 applications in a Wayland session. If you no longer need that option, remove just that request with the CLI’s `desactivate` command.

```sh
ism system component GraphicalServer desactivate Xwayland
```

### Choose a provider once

Some choices affect several recipes. Select a C library and ISM can use that decision wherever another component needs a particular implementation.

```sh
ism software C-Library selectdependency Glibc
```

| Required functionality | With Glibc | With Musl |
| --- | --- | --- |
| Argument parsing | Glibc | Argp-Standalone |
| File tree traversal | Glibc | Musl-Fts |
| Obstack allocation | Glibc | Musl-Obstack |

The available choices depend on your ports. The examples below illustrate individual operations. Follow the [installation guide](https://github.com/Fulgurance/ISM/wiki/Guide) for the complete build sequence.

## Explore ports and software

A port is a collection of recipes. Each recipe tells ISM where to find the source, how to build it and what it requires. You can open a remote repository or a local directory.

```sh
ism port open https://github.com/Fulgurance/ProgrammingLanguages-Main
ism port synchronize
ism software search python
```

Verify a new signing key before accepting it. Open the other ports your system needs before calculating dependencies.

![Python search results showing the port, versions, architecture, build options and local patches.](Documentation/README/Search.png)

### Set compiler flags for a single release

Inspect the build environment, then override one variable for one version. Other versions keep their existing settings.

```sh
ism software Python showbuildenvironment
ism software Python-3.13.0 setbuildvariable CFLAGS "-O2 -pipe"
ism software Python-3.13.0 showbuildenvironment
```

Use `ism software Python-3.13.0 unsetbuildvariable CFLAGS` to inherit the software or target setting again. Explicit installer settings take priority.

### Configure installed software

A port can describe supported settings in a version-specific `Configuration.inf`. ISM saves the descriptor and security map during installation. Reinstall older installations once to pick up the descriptor.

```bash
ism software Openssh showconfiguration
ism software Openssh searchconfiguration MaxAuthTries
ism software Openssh setconfiguration MaxAuthTries 5
ism software Openssh resetconfiguration MaxAuthTries
ism software Openssh editconfiguration
```

Search matches keywords and descriptions. For a setting such as `Port`, select the server or client when prompted. The interactive editor supports Tab completion and previews changes before saving. Enter secrets only at the hidden prompt.

ISM checks the file against its descriptor before saving. It can create a missing file only when the provider allows it. Resetting a supplied setting restores its declared default or removes the explicit value if no default is specified. Resetting the last setting in a generated file removes the file if it has no other content. Review service-specific settings before reloading the service yourself.

### Declaring configuration syntax in a port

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

## Watch the installation plan take shape

The Python 3.13.0 recipe requires Zlib. Enabling its Sqlite option adds a requirement for SQLite 3.42.0 or later.

```sh
ism software Python-3.13.0 enableoption Sqlite
ism software install Python-3.13.0
```

![Selected Python dependencies. Zlib 1.2.13 or later is required. SQLite 3.42.0 or later is added when Sqlite is enabled.](Documentation/README/PythonDependencies.png)

During calculation, ISM shows elapsed time, the current software and the work remaining. The pending count can increase as ISM discovers more requirements. It also checks installed options, conflicting requirements and security advisories before ordering the build.

Review the installation plan before confirming. When you explicitly request a different version, you can choose which installed release to replace or keep an additional version if their files can coexist.

### Retry a completed build

If installation preparation fails after compilation, repeat the original install command. ISM automatically reuses an eligible build after checking its installer, options, dependencies, patches and environment. It recreates staging and verifies the sources again. Changes to earlier build steps require a fresh build.

Run `ism software installwithoutcheckpoint Gcc` to discard the requested build and start over. Dependencies can still resume, and ISM saves new checkpoints as usual. The same favourite rules apply as for `install`.

Checkpoints use temporary disk space under `/var/ism/installationcheckpoints/` in the target system. ISM discards the snapshot before it starts installing files into the system. Interrupted compilation and partially installed files cannot be resumed by this mechanism.

## Decide how to handle vulnerabilities

ISM checks advisories supplied by your ports. A dependency can trigger a warning even when it is already installed and the plan would reuse it.

```sh
ism software Python-3.13.0 showvulnerabilities
```

![The example port flags Python 3.13.0 for CVE-2025-4517 and lists corrected releases 3.12.11 and 3.13.4.](Documentation/README/Advisory.png)

**Severity** sets the minimum level that triggers action. **Policy** determines how ISM responds when a finding reaches that threshold and remains unresolved.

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

In the walkthrough, the interactive policy lets you answer `no` after reviewing the affected release and available fixes. Under the strict settings above, the same critical finding stops the plan automatically. A flexible version request lets ISM look for a compatible corrected release. An exact request for Python 3.13.0 keeps that version constraint.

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
