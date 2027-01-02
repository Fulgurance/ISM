![ISM — Ingenius System Manager. Freedom by design. Security by choice.](.readme/ISM-Checklist-Right-Banner.gif)

# ISM · Ingenius System Manager

[Installer API (HTML)](https://github.com/Fulgurance/ISM-Documentation/raw/refs/heads/master/ISM-Installer-API.html) · [ISM documentation](https://github.com/Fulgurance/ISM-Documentation) · [Commit reports](https://github.com/Fulgurance/ISM-Documentation/tree/master/Commits)

[Installation guide](https://github.com/Fulgurance/ISM/wiki/Guide) · [Benchmarks](#benchmarks) · [Storage](#plan-storage-before-installation) · [Security measures](#installation-checks-and-security-boundaries) · [Build workflow](https://github.com/Fulgurance/ISM/actions/workflows/crystal.yml) · [Report an issue](https://github.com/Fulgurance/ISM/issues) · [GPL-3.0](LICENSE)

**Freedom by design. Security by choice.** Build your own Linux system from source. Choose your C library, kernel, init system and desktop. Decide which protections your builds require. ISM shows the packages, security settings and tools in the installation plan so you can review the changes before they take effect.

> [!WARNING]
> ISM is under active development. Use a disposable virtual machine for testing. Follow the [installation guide](https://github.com/Fulgurance/ISM/wiki/Guide) to prepare a fresh target and open the ports before trying these examples.

## Compile ISM

From a trusted Linux x86-64 checkout, run this as your ordinary build user. Use Crystal with execution context support, a C toolchain, GNU binutils, OpenSSL development files, libarchive.so.13 with Zstandard, liblzma.so.5 (XZ 5.4 or newer), C.UTF-8, libseccomp.so.2 and libfuse 3 development files. Install Libgit2 development files for compilation (Fedora 45, `sudo dnf install libgit2_1.9-devel`). The ELF inspector loads libelf.so.1 at runtime.

```sh
cd ~/Documents/ISM
crystal build Main.cr --release --link-flags="-fuse-ld=bfd -Wl,-z,relro,-z,now,-z,noexecstack -pie" -o ism
LC_ALL=C readelf -Whld ./ism
```

Run `ism version show` to identify the build. Revision is the commit at compilation. Local changes means the checkout had edits or untracked files. Snapshot appears only for an exact tag on a clean checkout. For example, building on master and then switching your checkout to another branch leaves the installed command reporting master until you rebuild. Without usable Git metadata at build time, only Source ID appears. Source ID shows the first 24 hexadecimal digits of a SHA-512 digest over sorted project Crystal paths and their content hashes. It excludes compiler options and libraries. It helps compare sources and cannot authenticate an executable. Build from a trusted, stationary checkout.

Build from a trusted checkout as an ordinary user. Check for DYN, GNU_RELRO, BIND_NOW, a writable non-executable GNU_STACK and no writable executable LOAD segment. Install ./ism separately as /usr/bin/ism.

Install CoreLibraries.cr and the complete ISM, LibC, LibCrypto and Exception source directories from that exact checkout under /usr/lib/ism. Replace stale source trees without disturbing unrelated host files. Keep the files and directories root-owned, readable by the compiler and writable only by root. Reserve at least 14 exclusive IDs for ism in both /etc/subuid and /etc/subgid, starting at 65536 or higher. The internal compiler uses offset 11. The executable validator uses offset 12. Storage inspection uses offset 13. Keep Crystal, cc, ld.bfd, Bubblewrap, libseccomp, setpriv and chattr available on the managing host.

ISM ships as one executable with a source fingerprint. It compiles separate local tasks when needed for executable validation, installation, downloads, extraction, kernel recovery, transfers, inventory, storage inspection, ELF inspection or FUSE. For example, a build using only dm-verity can skip compiling the FUSE task. No persistent service is required.

ISM checks the installed sources against the build fingerprint. It compiles under a separate identity with cleared groups and no new privileges. It checks executable hardening and stores signed records in /var/lib/ism-tasks/internal. The signature binds the task to its inputs, including the compiler, cc, ld.bfd and flags. A valid stale record can be replaced. A bad signature stops use. Investigate the cache and source installation before retrying.

First use costs compilation time, RAM and disk space. Later runs can reuse authenticated programs. Sealed memory holds executable bytes. Where executable memory files are unavailable, the alternative requires fs-verity with 4096-byte blocks and executable storage under /var/tmp. It adds disk writes and verification work. If neither method is permitted, execution stops.

Install `libsodium.so.26` on the managing host for the default confidential allocator. Synchronise Implementations-Main and SecurityLibraries-Main before planning new installations.

## Executable validation

ISM checks its own executable through /proc/self/exe before starting the command line. This catches build mistakes. It cannot prove that a replacement copy of ISM is trustworthy. Install the executable and matching sources from the same trusted build.

Use GNU ld.bfd for ISM and its tasks. Provide 14 exclusive subordinate user IDs and 14 exclusive subordinate group IDs for ism in /etc/subuid and /etc/subgid. The compiler uses offset 11 and the validator uses offset 12. Check for overlapping allocations before extending a range. The validator requires setpriv, Bubblewrap, user and network namespaces and libseccomp.so.2.

GCC’s Installer.cr is compiled with ordinary Crystal optimisation and mandatory PIE, RELRO, immediate binding and non-executable stack flags. ISM uses GNU ld.bfd for this helper even when the package itself uses Mold. BUILDREQUIREMENTS controls package compilation. Providers do not need to add these flags to installer recipes.

A bounded Crystal reader inspects x86-64 Little Endian ELF executables with a glibc or musl interpreter. It checks the entry point, load ranges, PIE flag, GNU RELRO coverage of the dynamic table, immediate binding and a non-executable stack. It rejects writable executable segments, text relocation flags, RPATH, RUNPATH and unsupported layouts. Limits include 512 MiB per executable, 128 program headers and 64 KiB of dynamic entries. Static executables are outside this profile.

The same reader checks the initial validator directly to avoid asking a program to validate itself. ISM builds the validator locally before acquiring the publication lock for another task. Every other new task passes a protected descriptor to a separate validator with a dedicated identity, private namespaces, read-only libraries, a system call allowlist, a 512 MiB address space limit and a ten-second alarm. This replaces readelf output parsing for task publication. General dependency inspection retains Libelf and its optional Readelf cross-check.

ISM compares the immutable copy with the compiler output digest before inspection and signs the validated content. A changed compiler, reference linker, build flags or source fingerprint changes the cache identity. A valid stale task can be regenerated. An invalid signature stops execution. During one build the installer stays pinned across Prepare, Configure, Build and PrepareInstallation. Each phase runs in its own process with a fresh descriptor. A later build checks the signed file again.

Sealed memory consumes RAM while an installer is pinned. When executable memory files are unavailable, ISM can use a private fs-verity file on compatible executable storage in /var/tmp. This costs additional writes, storage and verification time. ISM stops if neither protection works. A digest mismatch never selects an alternative.

For example, an installer linked with a temporary library search path fails validation before signing. Rebuild ISM with the documented flags, check the host prerequisites and install the matching sources under /usr/lib/ism. Investigate signature failures before retrying. Changing the software linker cannot disable these checks.

## Kernel recovery

ISM keeps `/boot/config-<release>` as the configuration used to build that release. For example, enabling Btrfs in the working .config prepares a future build. The change takes effect when you install and boot the rebuilt kernel. If the working file is missing, ISM can seed a new candidate from the authenticated installation. Pending edits still use the source tree.

Use ism kernel search CONFIG_IKCONFIG to check embedding. The supplied providers request CONFIG_IKCONFIG=y for fresh defaults. Use ism kernel disable CONFIG_IKCONFIG to opt out or ism kernel enable CONFIG_IKCONFIG to enable it. Choose the built-in mode when prompted. Existing configurations keep their choice. CONFIG_IKCONFIG_PROC controls access through /proc/config.gz separately.

The managing host needs Bubblewrap, libseccomp.so.2, zlib, libzstd.so.1, liblzma.so.5 and libbz2.so.1. The local Crystal task streams x86 bzImage payloads compressed with Zstandard, Gzip, XZ, LZMA or Bzip2 and can scan uncompressed ELF data. Legacy LZ4 and the kernel LZOP profile with Adler-32 require liblz4.so.1 and liblzo2.so.2 respectively. Unsupported formats stop extraction. Keep the authenticated configuration for these systems.

Existing kernels without a signed ISM record require manual review. Keep their boot entries and install a trusted kernel under a distinct release before relying on recovery. ISM does not automatically trust an old installation.

## Benchmarks

### Protecting disk and recovery passphrases

A release-mode Crystal prototype on x86-64 Linux alternated two allocators with 4 KiB pages. For four live 512-byte buffers, median allocation, protection changes, simulated input and release took 40.68 µs with ProtectedMemory and 60.78 µs with Libsodium 1.0.23 over 3,000 batches each. Both locked 16 KiB. One buffer took 9.07 µs and 14.79 µs respectively over 10,000 trials each. These measurements exclude prompts, key derivation, log handling and installation. The faster prototype does not establish equal security assurance.

### Inspecting a recovery disk

A 384 MiB virtual GPT disk contained three partitions, LUKS2, two logical volumes and four Ext4 filesystems. In 24 runs per method, median inspection took 36.09 ms with independent commands and 27.72 ms with a Crystal prototype grouping readers by parser. Peak reader memory reached 8.20 MiB and 9.56 MiB respectively. Both tests used read-only images. These prototype measurements exclude LVM discovery, journal publication, TPM writes, final independent checks and installation time.

### Supervising storage commands

In a Linux 7.3.10 QEMU guest with two virtual CPUs and 1 GiB of RAM, a Crystal harness ran 20 sequential BusyBox true commands through ISM’s storage wrapper. Over six alternating trials, the median was 362.59 ms with independent cgroups and 345.99 ms with a group reused inside one transaction. With ProcessIsolation disabled, the transaction took 237.86 ms and lacked group containment. These timings measure launch and cleanup in emulation. They exclude disk writes and compilation.

### Preparing Linux mounts

In a Linux 7.3.10 QEMU guest with two virtual CPUs and 1 GiB of RAM, a C prototype ran 1,000 bind and unmount cycles in 221 ms with the descriptor API and 36.96 s with external commands. These are medians of three runs per method. The prototype excludes ISM ownership checks, disk probing, task compilation and installation. Emulation amplifies process startup costs. Separately, a non-release Crystal harness using the ISM mount code took a median 761 ms for 100 /dev bind and checked unmount cycles across nine runs in three guest boots (548–1,588 ms). These tests ran alongside host builds. They include ownership checks and use a different workload, so the timings cannot be compared directly with the prototype.

### Checking eight tasks and five installers

A release build of the restricted Crystal validator checked eight E1.8.6 internal tasks (23,500,592 bytes) in 19.38 ms and five hardened installers (14,357,128 bytes) in 9.81 ms. The installers used GCC 15.2.0, LLVM 21.1.5, Qtbase 6.10.0, Bash 5.3 and Zlib 1.3.1 recipes. These are warm medians over 25 runs per group on an Intel Core i9-10980HK with Crystal 1.22.3 while a test VM was running. They include process startup and system call filtering. They exclude namespace setup, compilation, signing and installation. These measurements do not predict total build time.

### Kernel recovery and module inventory

On Linux 7.4.0-5.cachyos1.fc45.x86_64, the release reader extracted a 301,084-byte configuration from a 17,794,048-byte Zstandard image in 177.6 ms with 74.5 MiB peak RSS. The restricted full-buffer prototype took 215.0 ms and 93.0 MiB. These are medians from 12 alternating runs per reader during other compilation work. They include process startup and filtering, and exclude Bubblewrap, task compilation and installation verification.

A separate warm-cache test of the four-thread inventory worker covered 6,652 regular files (193,722,746 bytes) in the same kernel’s module directory. The median of five runs was 146.9 ms. This measures inventory creation alone, excluding signing, namespace setup and kernel compilation.

**Reading the corrected mirror.** The Crystal release reader verified a test Ed25519 signature, parsed 1,505 sources and 49 additions and checked generation and consistency in a median 2.42 ms over 55 runs after two warm-ups on an Intel Core i9-10980HK. The binary catalogue was 303,760 bytes plus a 64-byte signature. The inputs were already in memory. This excludes HTTPS, archive downloads, extraction and installation. Other builds ran concurrently.

**Building the E1.9 manager.** One x86-64 Linux release build with a fresh Crystal cache took 235.15 seconds and peaked at 2578 MiB RSS. The executable occupied 20.8 MiB. Other builds ran concurrently. This measures the manager build alone and excludes first-use task compilation and package installation.

**Preparing GCC sources before mirror recompression.** A local Crystal harness used the signed GCC 15.2.0 entry and its 920,678,400-byte archive on Btrfs. Each row shows the median of three alternating trials. The first column includes a local copy, sync, protection, a full SHA-512 read and publication. The second checks the same cached file again. A release build ran concurrently. The harness used a private test cache and the test account. These timings exclude HTTPS, compilation and extraction.

| Source protection | First preparation | Cached verification |
| --- | ---: | ---: |
| FsVerity with SHA-512 | 3.77 s | 1.33 s |
| VerifiedFile with SHA-512 | 1.94 s | 1.30 s |

FsVerity spends additional time and disk space building a hash tree so the kernel can check blocks on read. Both methods stream data in bounded buffers. These trials did not measure peak RAM or disk allocation.

**Linking a GCC library.** We linked 114 GCC 15.2.0 libquadmath objects into a shared library on x86-64 with immediate binding and RELRO. Each driver had one warm-up and 20 timed runs in rotating order. Figures cover the compiler driver and link, excluding compilation and installation.

| Linker | Median elapsed | Median peak RSS (KiB) | Output (bytes) |
| --- | ---: | ---: | ---: |
| GNU BFD | 52.70 ms | 21,078 | 894,168 |
| LLD | 31.30 ms | 74,814 | 894,368 |
| Mold 3.1.0 | 47.49 ms | 6,932 | 899,152 |
| Wild 0.11.0 | 13.02 ms | 5,254 | 901,792 |

All four outputs exposed the same 94 function names and showed RELRO, immediate binding and a non-executable stack. LLD used 21.1.5 sources with LLVM 21.1.8. Wild won this workload. In a separate Linux 6.17.7 partial link test, Wild and LLD 22 rejected `--no-warn-rwx-segments`. BFD remains the compatibility reference. These checks do not establish compatibility for every port.

**Checking the linker plan.** Four separate Plasma Desktop resolutions across 1,574 releases produced 481 steps with Binutils and 482 each with Lld, Mold or Wild. Each alternative added its provider. This checks ordering only. The following timing comparison used the earlier catalogue.

**Planning a Plasma Desktop installation.** Starting with an empty target, ISM resolved Plasma Desktop 6.5.3 from 825 software names and 1,571 releases. All three paths produced the same 481 steps in the same order. Times are medians of five runs after warm-up with the filesystem cache intact. The release build of the test harness used an Intel Core i9-10980HK with 31 GiB of RAM.

| Catalogue operation | Load | Load through dependency resolution | Peak process memory |
| --- | ---: | ---: | ---: |
| Build and sign a new catalogue | 276 ms | 545 ms | 45.6 MiB |
| Verify and reuse a sealed mapping | 98 ms | 366 ms | 42.2 MiB |
| Verify and reuse private memory with simulated missing kernel support | 97 ms | 368 ms | 42.2 MiB |

The signed catalogue occupied 1.65 MiB. These measurements include checking port inputs. They exclude downloads, compilation and installation.

**Loading a larger collection.** To test distribution-scale metadata, we repeated the collection 24 times under distinct port names without installer files. For 19,800 names and 37,704 releases, initial generation took 8.80 seconds in one run. The median reload took 2.89 seconds over three runs, with 250 MiB peak process memory and 41.3 MiB on disk. This synthetic test measures catalogue loading alone. It does not represent a complete distribution or its dependency structure.

**Protecting build files.** These separate tests show the time and storage needed for two security operations. Each row reports the median of three runs.

| Operation | Workload | Elapsed time | Output size |
| --- | --- | ---: | ---: |
| [Save, sync and reread a checkpoint](#checkpoint-measurements) | GCC 15.2.0 source tree, 144,090 regular files | 13.18 s | 151.6 MiB |
| [Create an EROFS dependency image](#choose-a-dependency-image-format) | 837 files, 53.83 MiB | 0.94 s | 25.96 MiB |
| Create a SquashFS dependency image | Same 837 files | 0.09 s | 22.98 MiB |

The checkpoint test starts with an existing inventory. The image tests use four workers and Zstandard level 3. They exclude authentication and mounting. ISM does not collect performance profiles during installation.

## Find a command

Run `ism help` for the command list. Use `ism help software` to see its actions and `ism help software show` for the syntax of a single action. Each menu pairs the shortcut with its full name and purpose.

For example, `ism help port open` shows the shortcut `-o` and highlights the entire URL as one argument. In `ism settings show`, look above the table for host paths. Compare the **Host** and **Target** columns to check which compiler flags and job limits each system uses. A host-only installation shows one value column.

In a security change, read **Current** and **Requested** before confirming. For example, changing **Strace** to **Automatic** lets ISM choose an implementation. The protection remains configured. In an installation plan, review each affected software version separately, even when two versions share an advisory.

![ISM help with shortcut, action and purpose columns](.readme/Commands.png)

## Plan storage before installation

Start with `ism storage show` to match a Linux device path to a model and capacity. Use the detail view to check the serial number and current mounts. This example proposes a layout for a **disposable VM disk**. Substitute your own path only after checking the device.

```sh
ism settings settargetpath /mnt/ism
ism storage show
ism storage show /dev/nvme0n1
ism storage plan /dev/nvme0n1 withMountPoint=/:Ext4:100GiB
```

![Simulation of the existing layout menu and single confirmation for disk replacement](.readme/Storage.gif)

### Confidential input

ISM displays no password characters or asterisks. Type the passphrase and press Enter. Ctrl+Z at a confidential prompt clears the unfinished value and stops ISM. After fg, enter the entire value again. Ctrl+C cancels the prompt. A suspended ordinary editor cancels its current entry on return.

Before changing input mode, ISM saves the terminal settings and waits for a temporary guard in a separate process group. The guard has no permanent service or executable. A system call filter permits only channel I/O, a limited set of terminal operations and exit. If the manager dies, the guard checks the foreground group, session and expected input mode before attempting restoration.

For example, a killed foreground disk prompt can leave echo off. The guard attempts restoration while the shell session still owns the terminal. It cannot guarantee restoration after session loss, simultaneous loss of both processes or a foreground change during restoration. Reconnect if necessary. In an affected shell, type stty sane and press Enter. Never type a secret into an uncertain prompt.

Run ism security show ConfidentialMemory to inspect the mandatory layer. The host needs libsodium.so.26 for the default allocator, plus libseccomp.so.2 and Linux terminal support for interactive input. A missing guard or unsafe terminal stops input. The installation target and the running host have separate settings.

Automatic starts with Libsodium. For example, ism security host ConfidentialMemory setImplementation ProtectedMemory selects the experimental Linux allocator. Use ism security host ConfidentialMemory setImplementation Automatic to restore the default. ProtectedMemory uses guard pages and a checked boundary marker. It has less independent validation. Portable recovery cryptography still needs Libsodium.

For example, ism security host ConfidentialMemory addAlternative ProtectedMemory allows the native allocator if the preferred library cannot be loaded and fallback is permitted. This does not authorise unlocked memory. Removing this alternative prevents that automatic switch.

Locking is required by default. A global Reduced policy does not authorise unlocked memory. Only ism security host ConfidentialMemory setFallback Reduced allows this exception. Unlocked pages may reach swap. Interactive secrets require confirmation and signing operations report reduced protection. Restore the stricter policy with ism security host ConfidentialMemory setFallback Equivalent. Protection or integrity errors stop the operation.

For example, ISM sends disk credentials through a pipe to cryptsetup. The kernel and external libraries control their own copies. A configuration value that must be written to a file enters the ordinary configuration editor after confirmation. This protection does not encrypt configuration files or prevent a compromised manager from changing page permissions.

### Storage recovery

**Before upgrading**, finish outstanding storage operations. ISM refuses unsigned storage records from earlier versions. Keep the original records and installation environment available. Test on a disposable disk first.

On a third-party live system, mount a separate writable Ext4 or XFS partition at `/mnt/recovery`. Verify the device before continuing.

```sh
ism settings setrecoverypath /mnt/recovery
ism settings show
ism security show StorageRecovery
```

StorageRecovery defaults to Automatic. Required needs a provisioned TPM. Without provisioning, Automatic stops unless you explicitly authorise a reduced fallback with ism security host StorageRecovery setFallback Reduced. This keeps signed records, but restoring the whole host can hide a rollback. A TPM error or an invalid signature always stops recovery. Enable Required with ism security host StorageRecovery setState Required.

For a fresh live boot, retain the original TPM, select the same mount path and target, and use an independent recovery passphrase of at least 16 printable ASCII characters. Portable credentials require libsodium.so.26. The passphrase protects the recovery seed. Disk contents and recovery metadata are not encrypted by this option. Losing the host reference without TPM continuity requires independent investigation even with the correct passphrase.

After interruption, use the same target path and recovery mount, inspect the disk with ism storage show and run ism plan resolve. ISM checks identities and asks before resuming. For example, a verified LUKS2 container is reopened with its disk passphrase. A power cut during formatting leaves uncertain evidence. Stop and investigate that disk. Never delete records to force a retry. Recovery cannot restore erased data.

See the [technical guide](https://github.com/Fulgurance/ISM-Documentation/blob/master/Architecture.md#storage-and-recovery) for the required TPM setup, optional session-only mode and recovery limits.

**Stopping safely**

Press Ctrl+C once and wait for ISM to exit. For example, during partitioning ISM lets the current tool finish, checks the result where possible and stops before the next destructive step. Another Ctrl+C does not force a stop. If registration has started, ISM can finish it. Check the storage state before retrying. Cancellation cannot undo a disk write.

SIGINT, SIGTERM and SIGHUP request cancellation. ISM preserves the first signal and holds locks during cleanup. A verified checkpoint can be recorded before stopping. A busy step triggers a reminder after 30 seconds. If the machine loses power or ISM receives SIGKILL, cleanup may not run. Keep the journal and review the recovery decision with ism plan resolve.

**Storage checks**

For storage inspection on the managing host, provide libfdisk.so.1, Libblkid 2.41 or newer in the 2.x series, libseccomp.so.2, setpriv, Bubblewrap and 14 exclusive subordinate IDs for ism in both /etc/subuid and /etc/subgid. Check for overlaps before extending a range. The volume probe uses offset 13. ISM compiles it locally on first use. Keep lsblk for device discovery.

Automatic mounts require private mount namespaces, the Linux descriptor-based mount API and unique statx mount IDs. Use a host with these features enabled and permission to create namespaces. ISM tests a private temporary mount and opens the requested filesystem contexts before writing a partition table. If these checks fail, correct the host setup and retry. ISM never retries through the mount command.

For example, if another mount covers /mnt/ism/boot during cleanup, ISM refuses to unmount it. Check the disk and its children with ism storage show, close processes using the target and inspect the mount tree before retrying. A failed cleanup may leave volumes active. A rollback of mounts cannot undo formatting.

An offline installation uses a private mount namespace on a dedicated thread. Once the chroot is ready, Prepare, Configure, Build and PrepareInstallation each get a fresh view of /run, /tmp, /dev/shm and /dev/pts. ISM keeps the parent device, proc and sys mounts within the transaction. Mount isolation alone does not isolate the underlying devices. The existing build isolation policy still applies.

For example, a marker in /run from Configure is unavailable to Build. Keep generated files needed by a later phase in the build directory. Installer processes get a private /run through Bubblewrap. No extra installer declaration or service is required.

**Choose the target.** Run `ism settings settargetpath /mnt/ism` to choose the installation directory. ISM offers to register an already mounted system without formatting it. For an empty target directly under `/mnt`, target path setup and storage planning offer to create a missing directory or correct unsafe ownership and permissions. Confirming immediately sets the directory to `root:root` and `0755`. Disk preparation still requires `ism plan resolve`. ISM never repairs the parent, follows symlinks, or changes mounted or populated targets. Automatic correction is limited to directories owned by you, root or the ISM account. Selecting an existing mounted system only records the host settings and registration. During bootstrap, ISM assigns the roots of newly formatted Ext4 and Btrfs filesystems to `ism:ism`. The underlying mount directory stays root-owned. Chroot preparation returns the system tree to root while preserving ISM work areas. The storage record lives on the managing host in `/var/lib/ism-storage` and is tied to the target path.

**Configure before mounting.** Host settings apply to the host immediately. Target settings are saved for the selected target and stay pending even when it is mounted. Check the proposed values before resolving.

```sh
ism settings host setbuildjobs automatic
ism settings host setmemoryperjob 1536MiB
ism settings target setparallelism physical
ism settings target setArchitecture x86_64
ism settings target setVendor ism
ism settings target setOperatingSystem linux
ism settings target setAbi gnu
ism settings target setname Fulgurance
ism plan show
```

Open the ports you need and choose components before preparing the disk. ISM shares a Git cache across new targets and keeps each target’s choices separate. After preparation, the new system receives independent checkouts. Choose origins the new system can reach for future synchronisation.

**Review existing storage.** On an inactive disk with partitions, a partition table or a detected filesystem, ISM displays the existing layout. A blank disk goes straight to the proposed layout. Mounted, read-only and active devices remain protected.

1. **Keep the existing layout** leaves the disk untouched and exits planning. To use existing filesystems, mount them and register the target with `ism settings settargetpath`.
2. **Prepare a replacement plan** previews a new layout. Saving it does not write to the disk.
3. **Cancel** is the default. Both cancel and keep leave any previously saved proposal in place.

**Save the proposal.** Review the proposed layout. Answer `n` to leave the plan unchanged or `y` to save it. ISM stores one pending layout per target. The disk stays unchanged. Review it with `ism plan show`.

**Change a saved proposal.** Run `ism storage plan` without a device. ISM shows the saved disk identity, planned action and mount points before asking what to do. Review checks the live disk. Replace accepts a device and options. Remove asks for confirmation and clears only the proposal. Cancel is the default. Your settings, ports and component choices survive removal. Use `ism plan clean` only for unneeded installed software.

![Preview of the saved layout, removal question and remaining requests](.readme/Pending.gif)

**Apply with care.** Run `ism plan resolve` only when ready to partition the selected disk. ISM displays the disk identity and proposed layout. **Answering yes to the single replacement question authorises erasing the named disk, including all its partitions and data.** There is no second prompt to type the path. Answering no keeps the plan pending. ISM rechecks the target and disk before writing. It formats and mounts the volumes, writes UUID-based mount configuration and records their identities. If you requested components, ISM checks the software plan before disk preparation and continues installation in the same resolution. A storage-only request needs no open ports. Preparing storage alone does not make a bootable system.

| Choice | Behaviour |
| --- | --- |
| Default | One disk, GPT, detected boot mode, Ext4 on `/` using the remaining space. Home shares the root filesystem. Swap, encryption and LVM start disabled. |
| `withBootMode=Uefi`, `withEfiSize=1GiB` | FAT32 at `/boot/efi`. `withBootMode=Bios` reserves a BIOS boot partition instead. |
| `withFileSystem=Btrfs` | Set the default for data volumes. Creation supports Ext4 and Btrfs. |
| `withMountPoint=/home:Btrfs:8GiB` | Repeat for different paths. `/` is the system root. `/root` is the administrator’s home. Unspecified sizes share the remaining space. Use whole MiB, GiB or TiB. |
| `withEncryption=Luks2`, `withLvm` | Create an unencrypted boot volume. LUKS2 prompts twice with asterisks. Use LVM for multiple encrypted volumes. |
| `withSwap=4GiB` or `withSwapFile=4GiB` | Choose one. A swap file requires Ext4 on `/`. |

Use `ism -st -s` for the overview and `ism -st -p` for planning. Full option names have no leading dash. Preparation needs Linux, util-linux tools, the matching filesystem utilities and, when requested, cryptsetup or LVM2. The target plan uses `FileSystem` names and the ports’ `CAPABILITIES` declarations. Missing or ambiguous providers block resolution. Check bootloader, kernel and initramfs support before relying on a new layout.

If a required mount disappears, ISM stops publication. Run `ism settings settargetpath /mnt/ism` again to review missing mounts. ISM can restore plain Ext4, FAT and top-level Btrfs partitions, including manually registered ones. Check the displayed mount options before confirming. Restore custom subvolumes, encrypted volumes, LVM or special mount options manually. A complete replacement set of manually mounted filesystems requires explicit registration.

When the target is empty and unmounted, choose **Prepare a new storage configuration** to keep the path without mounting the old system. Use `ism storage plan` to propose a replacement. Replacement does not securely sanitise the device. Cancelling a pending proposal leaves the registration in place. A failed partitioning operation may leave a partial layout. Inspect the disk and the transaction record before recovery. ISM cannot restore erased contents. The next storage priority is creation across multiple disks. Automatic resizing, dual boot and additional filesystem backends remain future work.

## How ISM builds your system

Suppose you want to add Btrfs tools to an existing desktop. You can make the selection, compare it with the last applied configuration and then apply it.

```sh
ism component FileSystem enable Btrfs
ism plan show
ism plan resolve
```

The first command saves a choice. The second shows the pending change. The third calculates the packages and kernel features required, then asks for confirmation. Your partitions stay untouched.

| Concept | What it means | Example |
| --- | --- | --- |
| **[Component](#components)** | A system choice you control | Enable Glibc for `C-Library` or enable several filesystem tools. |
| **[Implementation](#implementations)** | A capability that software requires | A recipe asks for `Argp`. ISM finds a compatible provider. |
| **[Plan](#the-system-plan)** | The difference between your selections and the last applied configuration | Review a request to enable Btrfs and apply it. |
| **[Software](#individual-software)** | A package you can install, configure or update directly | Install Firefox or rebuild a particular version of GCC. |

[Build checkpoints](#build-checkpoints) · [Security profiles](#choose-security-protections) · [Advisories](#decide-how-to-handle-vulnerabilities) · [Unified configuration](#unified-configuration) · [Kernel settings](#build-the-kernel-your-software-needs) · [Maintenance](#maintain-the-system)

## What ISM manages centrally

A port explains how to build a release. ISM combines those instructions with the administrator’s choices and the installation records for the selected target. The distinction matters when a port changes or several packages share a dependency.

| Responsibility | What ISM decides or records |
| --- | --- |
| Ports and recipes | The port identifies its contents. ISM checks package identity against the directory layout and records the installation origin. |
| Components and implementations | The component registry tracks selected providers. The resolver matches required capabilities to compatible implementations. |
| System plan | ISM compares requested and applied choices, orders builds and checks whether a pending change affects a direct request. |
| Environment | The resolver separates login variables, general build settings and variables a dependency supplies to its consumers. |
| Configurations | Installed defaults, explicit choices, file ownership and edit history guide upgrades and resets. |
| Accounts and files | Account declarations and security maps describe ownership, permissions and other file attributes. Ownership checks run before publication. |
| Kernel and boot preparation | ISM collects kernel requirements and manages exported headers independently of the running kernel. |
| Installation | Source checks, installer analysis, build checkpoints, staging, stripping and installation records follow a shared workflow. |

For example, making English/UK the default changes the desired language. After you resolve the plan, the Language component owns `/etc/locale.conf`. Bash reads that file when a login session starts. An installer that compiles a package still receives the build locale requested by the component.

## Components

### Linker

The linker combines compiled objects into programs and libraries. Use Binutils for GNU BFD, the reference choice. To try Mold on future native builds, inspect the pending plan before applying it.

```sh
ism component Linker show
ism component Linker setDefault Mold
ism plan show
ism plan resolve
```

Choose Binutils, Lld, Mold or Wild. ISM plans installation of a missing selection and keeps required build tools ahead of their consumers. A package can require another linker. Changing the preference alone leaves installed binaries in place. If a command fails under a different linker, the warning suggests a comparison and does not establish the cause. To restore the reference, run `ism component Linker setDefault Binutils` and review the plan again.

ISM intersects all matching lists for the phase, pass and option. An empty intersection stops planning. A pass must permit Bfd and retains its cross toolchain. Without a matching list, the recipe keeps its existing settings. For native builds ISM uses the preferred driver when permitted, otherwise the first permitted driver in Bfd, Lld, Mold, Wild order. Check the actual link command when maintaining a port. Build systems can ignore `LD` or `LDFLAGS`.

### Component choices

Run `ism component setupall` or `ism component -sa` to fill unset components. ISM preserves existing choices and explicit disablement. Unavailable selections are marked in place. ISM remembers the original missing choices for this target. Opening the relevant port or successfully running `ism port synchronize` retries them automatically. Only newly enabled choices appear after the port summary. Manual choices take precedence, and disabling a pending choice cancels its retry. Without a previous setup request, port operations leave components alone. Review pending changes with `ism plan show` before running `ism plan resolve`.

Providers list initial choices under `DEFAULTSELECTION` in the component descriptor, one per line. Use qualified software names or catalogue identifiers. For components with `DEFAULT` set to `true`, the first available choice becomes the preferred value. Omit the list to leave selection to the administrator.

Start with `ism component show` to see the available components. Inspect a single one with `ism component C-Library show`. Its descriptor defines how many choices are allowed and which requirements apply.

Use **enable** for every component. With one permitted choice it schedules a replacement. With several it adds a choice. A full set requires an explicit removal first. **Disable** cannot remove a mandatory last choice or a filesystem required by registered storage. Disabling a choice leaves installed software in place.

```sh
ism component shell enable bash
ism component shell setDefault bash
ism plan show
ism plan resolve
```

For a manual component with a single slot, `setdefault` and `enable` select the same value. For example, `ism component timezone setdefault europe/london` selects `Europe/London`. Run `ism component timezone` to see the actions supported by the current target.

For components declaring `DEFAULT` as `true`, the first enabled choice becomes the default. Use `setdefault` to enable an available choice and make it the default in one step. Components that allow multiple choices keep the previous default enabled. If all slots are occupied, disable a choice before adding another. Shell records ISM’s preference and leaves account login shells unchanged. Language controls the default locale. Repeating a choice leaves the settings file untouched.

![Preview of enabling a component and choosing a default](.readme/Components.gif)

### Enable one provider

On a fresh x86-64 target, these commands choose the architecture, kernel sources, C library, init system and bootloader.

```sh
ism component Architecture enable X86
ism component Kernel enable Linux-Kernel-Sources
ism component C-Library enable Glibc
ism component Init enable Openrc
ism component Bootloader enable Grub
```

Choose the C library before building the system. ISM prevents a direct switch between Glibc and Musl on an installed system because existing binaries depend on their runtime and dynamic linker.

### Enable several providers

A system can use multiple shells or filesystem tools. You can also choose the desktop, window manager and login screen independently.

```sh
ism component Shell enable Bash
ism component FileSystem enable Ext4
ism component FileSystem enable Btrfs
ism component GraphicalServer enable Wayland-Protocols
ism component GraphicalServer enable Xwayland
ism component DesktopEnvironment enable Plasma-Desktop
ism component WindowManager enable Kwin
ism component DisplayManager enable Display-Manager-Init
ism component DisplayManager enable Sddm
```

Use `ism component GraphicalServer disable Xwayland` to withdraw that selection. Another package may still require Xwayland. Review unused packages separately with `ism plan clean`.

### Choose a default locale and time zone

```sh
ism component Language search english
ism component Language enable English/UK
ism component Language setDefault French/France
ism component Timezone search europe/p
ism component Timezone enable Europe/Paris
```

Full command and action names accept lowercase or mixed case. Shortcuts keep their exact spelling. Run `ism component language` to see the action syntax without changing your selections. The same pattern works with `ism software Bash` and `ism implementation Argp`. ISM checks the supplied name when you run an action.

```sh
ism component language setdefault French/France
ism plan show
```

![Preview of contextual help and lowercase actions](.readme/ContextHelp.gif)

Use `-s` for `show`, `-se` for `search`, `-e` for `enable`, `-d` for `disable` and `-sd` for `setDefault`. Search requires a term. Language and timezone names are case-insensitive. The default encoding is UTF-8, so `english/uk` and `English/UK-UTF-8` select the same locale. Use `ism component Language show` to check your selections.

Here, French is the default, British English is also available, and the clock follows Paris time. The Language and Timezone components manage `/etc/locale.conf` and `/etc/localtime`. ISM tracks ownership so an unrelated package cannot silently replace those files.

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

A consumer can use `Component:C-Library` to depend on the selected C library. For a capability such as argument parsing, it can request `Implementation:Argp`. A reference to a multi-selection component such as `Component:FileSystem` would be ambiguous. The system plan collects the enabled providers.

## The system plan

Run `ism plan show` before mounting to review the target, changed settings, port count and saved storage layout. The storage summary uses the saved proposal. ISM checks the live disk before applying it. Component changes use the same layout on an installed system. Green marks additions, red marks removals and white marks unchanged choices. The default appears first.

![Preview of a new target with storage and component choices](.readme/Plan.gif)

![Preview of changing the default language on an installed system](.readme/PlanLanguage.gif)

The animation starts with an empty disk. It skips ahead after opening ports to an installed base system, then follows a complete two-package installation. Times and sizes are illustrative.

![Simulated installation from a component choice through the final summary](.readme/Resolve.gif)

The plan takes the place of the former `HostConfiguration` package. ISM tracks your desired choices separately from the last configuration it applied. Components contribute requirements, while the actual software appears in the installation list.

During the initial system build, ISM schedules temporary passes only for the selected Bootstrap provider and its dependencies. It uses one compatible release per tool, ordered by the port’s version history. A completed temporary pass keeps that release selected when you resume. Conflicting requirements stop the plan before compilation.

For example, if the base system needs Python 3.13 and an application also needs Python 3.12, only Python 3.13 runs its temporary pass. ISM builds Python 3.12 normally after the native toolchain is ready. Both releases must be allowed to coexist.

| Command | When to use it |
| --- | --- |
| `ism plan show` | Inspect selections, explicitly requested software and pending changes. |
| `ism plan resolve` | Build the selected system or apply structural changes. Reuse compatible installed providers where possible. |
| `ism plan update` | Apply the plan and check installed software for updates and rebuilds. |
| `ism plan clean` | Review software no longer required and confirm removals separately. |

For example, after adding Btrfs tools, part of `ism plan show` might look like this.

```text
  System configuration

    FileSystem              Ext4
                          + Btrfs

    Status                  Pending changes

    Run ism plan resolve to apply the changes.
```

A green `+` marks an addition and a red `-` marks a withdrawal. **Missing selections** means a mandatory choice is incomplete. **Up to date** means the component selections match the applied configuration. To check for newer software releases, synchronise the ports and run `ism plan update`.

### What happens to a direct request?

Suppose you enable Btrfs support in Udisks while a filesystem component change is pending. If that change affects the installation, ISM explains the dependency and asks you to resolve the plan first. An unrelated request such as installing Nano can still proceed.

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

### Find software

Search ignores capitalisation and lists exact names first. Each result shows the newest available version, installation status and a short description. In this example, Python 3.12.7 is installed and 3.13.0 is available.

![Python search with the exact match first and two related packages](.readme/Search.png)

A close spelling match suggests a command you can run. ISM leaves the actual choice to you.

![A search for pyhton suggests Python](.readme/Suggestion.png)

### Inspect one software version

```sh
ism software Python show
ism software Python-3.12.7 -s
ism software showpatches Python-3.12.7
```

The first command opens the latest version. The second uses the `-s` shortcut to inspect a specific release. The detail view lists available and installed versions, build options and any declared components or implementations. When local patches exist, the view shows their count and the command for inspecting them.

![Python details with available and installed versions and build options](.readme/Software.png)

## Environment management

Use `show` to inspect system and build variables. Use `search` to include dependency declarations and look up a variable or provider by name.

```sh
ism environment show
ism environment search java
ism environment set JAVA_HOME /opt/jdk-24.0.1
ism environment reset JAVA_HOME
```

The example requires the matching installed JDK. Setting a system directory selects a declared provider path. Reset releases that preference. When several versions of the same provider are installed, automatic selection prefers the newest completed version. If different providers offer incompatible values, inspect their declarations before choosing a value.

| Scope in `PROVIDEDENVIRONMENT` | Where the variable is used |
| --- | --- |
| `dependency` | Consumers of the selected dependency. This is the default for a software recipe. |
| `build` | General compilation settings. Package-specific settings can refine them. |
| `system` | Login settings. ISM generates `/etc/profile.d/ism.sh` for supported software exports. The Language component keeps `LANG` in `/etc/locale.conf`. |

The shortcuts are `-s` for show, `-se` for search, `-set` for set and `-r` for reset. New login sessions see the updated profile. Existing processes keep their environment. Graphical sessions and services need their own integration if they do not read the login profile.

To change general compiler flags, review the proposed value and then resolve the system plan.

```sh
ism environment set CFLAGS "-O2 -pipe"
ism plan resolve
ism environment reset CFLAGS
ism plan resolve
```

These commands accept a restricted set of compiler flags and declared system directories. Use the Language component to change the locale. Java applications should specify the libraries they need. The login profile does not scan every JAR under `/usr/share/java`.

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

Choosing Btrfs for a target filesystem gives ISM a reason to include Btrfs-Progs. Its recipe adds libraries and build tools. Enabling PosixAcl also requests kernel support for Btrfs access control lists. The workspace inventory has its own requirements, including Libarchive and Zstd.

![How Btrfs, software dependencies, build tools, options, kernel features and security requirements contribute to the installation plan](.readme/PythonDependencies.png)

This example shows selected requirements. ISM also considers the chosen components and providers, installation passes, version constraints, installed software and pending requests. Use `ism plan show` to review the order and the reason for each entry.

During calculation, ISM shows elapsed time, the current software and the work remaining. The pending count can increase as ISM discovers more requirements. It also checks installed options, conflicting requirements and security advisories before ordering the build.

If two packages need each other, ISM first looks for a compatible installed provider. Where an optional feature can safely break the cycle, ISM can build a reduced version, build its dependency and then complete the original package. Consumers that require the feature must wait for the completed version.

### Build parallelism

New configurations use automatic job counts and a 1 GiB estimate per job. ISM estimates jobs in the plan and recalculates them at each phase. It checks CPU affinity, visible cgroup v2 limits and available memory. It reserves 15% of effective total memory for the system, bounded between 1 and 4 GiB. Automatic mode budgets 25% extra per job when deciding whether to use sibling threads.

Use `ism settings host setparallelism physical` for physical cores or `logical` to allow all available threads. Use `automatic` to restore the default. Use `ism settings host setmemoryperjob default` to restore the estimate. Replace `host` with `target` for the target configuration.

A manual count such as `ism settings host setbuildjobs 4` remains subject to CPU and port limits. Exceeding the memory estimate requires confirmation. If capacity is unknown, ISM warns and uses one job. An unmet or unverifiable minimum stops the build.

Ports can add optional rules in `Information.inf`. This example leaves compilation parallel and limits staged installation to one job.

```text
BUILDREQUIREMENTS
    memoryPerJob: 1536MiB
    phases: Configure, Build

    maximumJobs: 1
    phases: PrepareInstallation
```

The larger memory estimate applies. Rules can also specify `minimumMemory`, `parallelism`, `option` and `passes`. Separate phase and pass names with a comma and a space. Keep command-specific limits in the installer.

### Build tools and runtime dependencies

ISM reads `BUILDDEPENDENCIES` when planning a compilation. It uses `DEPENDENCIES` to decide what the installed software needs to keep. For example, a program that links to Zlib and uses Make could declare the following subset of its requirements.

```text
DEPENDENCIES
    @BaseLibraries-Main:Zlib
BUILDDEPENDENCIES
    @BaseLibraries-Main:Zlib
    @ProgrammingTools-Main:Make
```

Declare a library in both sections when both roles apply. Each active feature can add `buildDependencies` under `OPTIONS`. Each temporary `PassN` uses its own build list independently of the normal build and its feature options. Declare separately packaged tools explicitly.

During a bootstrap, the cross-toolchain stage still uses the running build environment. Later builds can use earlier passes. A fresh target with verified dependency images needs an authenticated bootstrap toolchain. Distribution of that toolchain is pending. ISM stops if required images cannot supply the initial tools.

Installation records preserve the build requirements and the fingerprint of the environment supplied by build tools. Updating a tool alone does not require rebuilding its former consumers. Changes to local build settings and runtime library compatibility are evaluated separately.

Build tools remain installed after compilation. Review `ism plan clean` to remove tools that are no longer needed. Favourites, active components and runtime requirements can keep a tool installed.

### Why repeated calculations can be fast

Suppose two applications need the same library. One requires an extra feature. ISM can reuse the first lookup, but the second request may change which dependencies the library needs. The planner checks the combined requirements before reusing the earlier result.

| Technique | How it reduces work | Source |
| --- | --- | --- |
| Local catalogue | Check input digests, regenerate changed records and publish a signed snapshot atomically. | [CatalogueIndex](ISM/CommandLine/CatalogueIndex/CatalogueIndex.cr) |
| Memoisation | Cache repeated version lookups and stable dependency expansions for a calculation. Revisit a node when a new request changes its options. | [SoftwarePlanning](ISM/CommandLine/SoftwarePlanning.cr) |
| Fixed-point iteration | Repeat dependency expansion until provider and option choices settle. Detect repeated states so conflicting choices cannot loop indefinitely. | [SoftwarePlanning](ISM/CommandLine/SoftwarePlanning.cr) |
| Iterative Tarjan algorithm | Find strongly connected components in linear time in the number of nodes and edges. Explicit stacks avoid recursive graph traversal. | [PlanGraph](ISM/PlanGraph/PlanGraph.cr) |
| Packed bitsets and population counts | Each bit represents a reachable dependency. Bitwise unions combine shared branches, so a library reached along two paths counts once. ISM releases a mask after its last consumer. | [PlanGraph.weights](ISM/PlanGraph/PlanGraph.cr) |
| Kahn’s topological sort | ISM queues nodes whose prerequisites are satisfied. When a node finishes, only its dependants need a readiness update. ISM preserves its tree-size priority when scheduling ready work. | [PlanGraph.order](ISM/PlanGraph/PlanGraph.cr) |
| Best-first search | Explore authorised cyclic groups locally. Prefer fewer temporary builds, then fewer disabled options. Skip states already examined. | [CodependencyPlan](ISM/CommandLine/CodependencyPlan/CodependencyPlan.cr) |
| Build fingerprints | Compare effective variables and selected providers with the saved build. This helps identify which builds a settings change affects. | [SoftwarePreferences](ISM/CommandLine/Context/SoftwarePreferences.cr) |

The linear bound applies to finding graph components. Resolving complex option conflicts and searching for a valid bootstrap order can take longer. A first run after changing ports can also cost more than a repeated calculation.

### Installing multiple versions

Each software directory contains one `Versions.inf`. The provider lists families and releases from oldest to newest. Keep every published release in its original family and relative order, even after removing its installer. Insert missing releases between existing entries. A historical entry can serve as a dependency boundary without being installable.

```text
MULTIPLEVERSIONS
    Family
VERSIONS
    name: 3.12
    releases:
        3.12.0
        3.12.7

    name: 3.13
    releases:
        3.13.0
```

The release directory and `VERSION` in `Information.inf` use the same public spelling. For example, `Openssh/9.9p1/` uses `Openssh-9.9p1.tar.xz` with the main directory `Openssh-9.9p1/`. Use ASCII letters or digits first. The remaining characters can also include dots, underscores, plus signs and hyphens. A release is limited to 200 bytes and cannot end in a dot. Case-only duplicates are rejected.

| Policy | Releases that can coexist |
| --- | --- |
| Single | One release of the software |
| Family | One release in each family |
| Full | Each distinct release |

Automatic updates stay in the installed family. Select another family explicitly by installing its public release. Filesystem ownership checks still apply. A dependency such as `@ProgrammingLanguages-Main:Python[3.12]>=3.12.0` accepts only releases in the 3.12 family at or above the listed boundary. Omit the comparison to select the entire family.

### Local software catalogue

Search for SSH software and inspect one result.

```sh
ism software search ssh
ism software Openssh show
```

Search shows the query and match count, then lists each port, software name and version with its installation status on the right. The show command groups architecture, website, versions and build options under coloured headings. The description helps distinguish the OpenSSH package from related libraries, accounts and groups.

ISM builds one signed binary catalogue per target from the open ports. Keep the version and software declarations in the ports. ISM checks input contents and regenerates changed records automatically. A dedicated local key authenticates the cache. You still need to trust the ports you open. Each plan resolves versions against current options, installed software and local rules.

Readers verify a complete snapshot before using it. Where sealed memory is unavailable, ISM can verify a private copy that lacks kernel seals. A failed signature stops the operation. A read-only query can use the port declarations directly when the catalogue is absent. After a port change, review a fresh plan before applying it.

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

## Private compilation workspaces

Each compilation attempt starts in a fresh private directory. Use `sourcePath` for prepared inputs, `buildPath` for separate output and `stagedPath` for files awaiting installation. After preparation, build commands see the source directory read-only. Use `inSourceBuildPath` when the software writes into its sources. ISM creates the working copy on first use and preserves it through the remaining phases. For two independent builds use `inSourceBuildPath(entry: "Static")` and `inSourceBuildPath(entry: "Shared")`. No installer directory declaration is needed.

```sh
ism security show workspaceintegrity
ism security host workspaceintegrity
ism security host workspaceintegrity setImplementation automatic
```

ISM tries BtrfsSnapshot, Reflink and PrivateCopy in that order under the configured fallback rule. All three require a matching inventory. Snapshots share storage initially and cover a single subvolume. Reflinks share data and recreate each file. Full copies require the most initial space. Reserve space for later writes with every method. The restricted Crystal worker reads every file and the scan uses up to four hashing threads. On a GCC source tree, preparation plus verification took 2.78, 6.72 and 7.40 seconds respectively in prototype tests. Peak scanner memory was about 9 MiB excluding filesystem cache. These figures cover workspace preparation only.

Before preparing a fresh target, test the mandatory installer sandbox from the live session. On Kubuntu install `bubblewrap` and `util-linux`. Run the following after creating the locked `ism` service account.

```sh
(cd / && sudo -u ism -g ism -- env -i /usr/bin/bwrap --unshare-all --new-session --die-with-parent --cap-drop ALL --ro-bind / / -- /usr/bin/true) && echo OK
```

If the check fails, inspect the host error and kernel audit log before retrying. Target isolation settings do not control this check.

The host needs Bubblewrap, Crystal with execution context support and Libarchive with Zstandard (libarchive.so.13). The WorkspaceInventory implementation supplies the library on the target. The installation runtime keeps an independent Ed25519 identity under `/var/lib/ism-integrity/checkpoints`. Protect it against loss. Signing checks the recorded state between phases. Use process and filesystem isolation to restrict running tools.

In the GENERAL section of the relevant settings file, `compilationCheckpoints` defaults to true and `retainFailedWorkspaces` defaults to false. Enable retention only for debugging. Treat retained .failed directories as untrusted, inspect them as data and remove them when done. They can occupy the entire build size. ISM never resumes a failed directory. Unexpected or altered attempts require inspection.

## Build checkpoints

Imagine GCC finishes compiling, then a command fails while preparing the files for installation. Fix the problem and repeat the original command.

```sh
ism software install Gcc
```

ISM checks the saved build against the current recipe, options, dependencies, patches, sources and environment. If the build is still valid, ISM verifies the sources again, restores the completed build and prepares a fresh staging directory. A change to an earlier compilation step triggers a rebuild.

To force a fresh build for GCC, use the following command. GCC will neither resume nor save a checkpoint for this request. Dependencies follow their usual settings.

```sh
ism software installwithoutcheckpoint Gcc
```

For an installed package, `ism software rebuild Gcc` also starts fresh but can save a replacement checkpoint. The boolean `compilationCheckpoints` still controls saving. No duration threshold applies.

The restricted inventory worker hashes the same file bytes it archives. It checks the complete result against the signed phase inventory, including a separate source digest. Hard links across the source boundary are rejected. The runtime reads the temporary archive back before publishing it. On resume it verifies the restored tree again. The updated worker changes checkpoint compatibility, so expect a fresh build after upgrading.

Within one installation, a matching SHA-512 fs-verity measurement allows reuse of a compiler digest. Ordinary compiler files are hashed again. A changed identity stops the task.

A signed record covers the Zstandard archive digest and the inventory of the tree. ISM verifies both before resuming. Damaged records stop the installation. Review old unsigned checkpoints before starting a fresh build. Checkpoints need temporary space under `/var/ism/installationcheckpoints/` on the target. ISM discards the snapshot before installing files into the system. It cannot resume a half-finished compilation or roll back a partial installation.

### Checkpoint measurements

Three alternating local trials per method used the GCC 15.2.0 source tree (144,090 regular files) after a phase inventory was available. The reference worker included the same binary filename fix. The timer includes saving, syncing and rereading the archive. CPU and peak process memory also include the initial inventory. Other builds were active. These are component measurements and do not predict installation time.

| Median | Earlier save | Combined save |
| --- | ---: | ---: |
| Elapsed | 12.06 s | 13.18 s |
| CPU time | 20.91 s | 17.27 s |
| Peak process memory | 10.8 MiB | 14.0 MiB |
| Archive | 156.7 MiB | 151.6 MiB |

The sequential archive stream reduces duplicate work but can take longer than parallel scans. Allow temporary space for the full archive. ISM does not collect performance profiles during installation.

## Applying security metadata

ISM can apply ACLs through libacl and explicit SELinux contexts through libselinux. It keeps policy lookup in separate processes. Target ownership traversal uses pinned descriptors and skips protected mounts and ISM working directories. Missing libraries or unavailable descriptor paths can require `setfacl`, `chcon` or `find` with `chown`. Keep these tools available. The alternatives use path names and require a stable, trusted destination. ISM logs the method and stops on an application error.

Direct library calls avoid starting a process per file. They load trusted host libraries into the manager and need no extra on-disk cache. A local test of 200 ACL changes took 12 ms through libacl and 207 ms through setfacl. These figures exclude policy lookup. On 10,000 already-owned files, descriptor traversal took about 30 ms versus 20 ms for find, with roughly 2.5 MiB more peak process memory. Pinning each object reduces exposure to path changes.

## Installation checks and security boundaries

These controls apply at different stages. A successful check in one stage does not establish that later code is safe.

| Area | What ISM checks or protects |
| --- | --- |
| Access and privileges | The CLI rejects direct root invocation and checks membership in the `ism-admin` group (GID 251). It clears supplementary groups, drops to the ISM account and restores elevated access around privileged work. Restrict membership to trusted administrators. |
| Concurrent operations | A writer lock serialises changes. Resource locks coordinate queries and updates. The installation runtime inherits the locks needed to protect active work. |
| Trusted inputs | ISM requires HTTPS for remote ports, public keys and mirror downloads. It verifies the signed mirror catalogue and every selected archive digest. Local repositories require an explicit path. |
| Ports and dependencies | Descriptor validation checks identity, version history, target architecture, options and component selections. The resolver checks dependency constraints, blocked releases and protected component replacements. Local rules and provider changes deserve the same review as upstream recipes. |
| Advisories | The security audit and installation plan evaluate version-specific findings against the selected severity threshold and policy. Results depend on the advisories supplied by the ports. |
| Installers | The [installer analyser](ISM/InstallerAnalyser/InstallerAnalyser.cr) checks Crystal syntax and permitted calls before confirmation. Task generation uses the reviewed snapshot. ISM controls publication, bootstrap transitions and post-install maintenance. |
| Patches and local tools | Patch checks bind local changes to source evidence. A CVE declaration alone cannot demonstrate a fix. Local tools have phase, pass, path and argument constraints. ISM checks the declared checksum for the system-triplet helper. |
| Build environment | ISM separates source, work, build and staged paths, checks executable availability and restricts environment exports to privileged helpers. The task workspace checks trusted directory ownership and permissions. Cleanup uses reduced privileges. |
| Storage | Planning checks disk identity, capacity, active users and on-disk signatures, even when the device inventory omits filesystem details. Execution rechecks the saved proposal, requires a terminal and checks the resulting mounts. An unfinished transaction blocks normal reuse. Registration checks filesystem identity before installation and publication. |
| Secrets | LUKS2 input is masked and passed to cryptsetup on standard input. The plan and mount records contain no passphrase. The number of asterisks reveals the input length. |
| Publication | Destination and ownership checks protect existing files and symlinks. ISM records installed paths, processes account and service declarations and coordinates shared cache updates. |
| File security | Security maps describe owners, groups, modes, ACLs, Linux capabilities and SELinux labels. Application depends on the target filesystem and enabled system support. Mount checks protect metadata operations from unexpected filesystems. |
| Configuration | ISM validates staged setting requests, tracks ownership, preserves administrator choices and checks for concurrent edits. Configuration history supports review. |
| Recovery and diagnostics | Build checkpoints record completed work. Task recovery and diagnostic logs help locate failures. A checkpoint cannot undo publication or recover an erased disk. |

### Prepare verified sources

ISM uses a locally compiled Crystal HTTPS task and calls libcrypto directly for Ed25519 verification. The managing host needs trusted CA certificates. Python and the OpenSSL command are no longer needed for source preparation. The separate mirror publishing tools keep their own requirements. The mirror setting takes a hostname such as `ism-mirror.co.uk`. Use final HTTPS URLs for Git ports.

ISM authenticates the unified mirror catalogue first. Automatic preparation schedules the first two packages that need sources, including all their additions. The window advances as installation proceeds. For example, Binutils can start once all its inputs are verified while GCC is still downloading. ISM waits if compilation catches up. Storage changes and compilation analysis require complete preparation first. A storage-only plan downloads no sources.

In the GENERAL section of /var/ism/settings/Settings.inf, sourcePreparation accepts Automatic or Complete. Complete verifies the whole queue before installation. downloadParallelism accepts Automatic or a number from 1 to 16. Automatic limits new transfers to four and checks available processors and memory between files. It uses one transfer if it cannot read capacity. These settings apply on the machine running ISM.

Press Ctrl+C once and wait for ISM to exit before retrying. Never remove an active lock. The manager keeps private partial files under /var/cache/ism/sources. It can resume across plans and catalogue generations if the key URL, owner, filename, size and SHA-512 agree. A full response restarts the file. An inconsistent range stops preparation. Temporary network errors get up to three attempts. If a later download remains interrupted, its package waits for a successful retry on a new run. Authentication failures stop the operation immediately.

SourceIntegrity requires a full SHA-512 check against the signed catalogue. FsVerity adds kernel checks on reads. The manager records the method and checks stored verity evidence before copying. On an unsupported filesystem, the default Equivalent policy stops. Only permit Reduced fallback if you accept VerifiedFile without continuous kernel checks. It saves sealing time and tree space. Both methods use bounded buffers. A changed digest or lost protection stops installation even with Reduced fallback.

Inspect the host first. The second example permits the reduced alternative. The third restores the inherited fallback rule.

```sh
ism security host sourceintegrity
ism security host sourceintegrity setFallback reduced
ism security host sourceintegrity setFallback inherit
```

ISM verifies Mirror.bin at the HTTPS server root with Mirror.sig and the accepted Ed25519 key. A single signed generation covers sources and additions. Mirror.inf is a private inspection copy. It is never read by ISM.

Each record binds a filename, software identity or standalone marker, stored size and SHA-512. Every .tar.xz record also declares XZ compression, entry count, explicit and implicit directory counts, extracted bytes, largest file, maximum depth and counts of symbolic and hard links. Conflicting records stop preparation.

Publish the two root files and changed payloads together. Increment the generation and renew before the 90-day expiry. Check the public key independently on first use. A lower generation or different bytes at the same generation stop installation.

For example, a Bash build after GCC may reuse the root catalogue when the server confirms its ETag over HTTPS. ISM still fetches the signature, authenticates the bytes and applies generation and freshness checks. Without a usable ETag it requests the full catalogue. An invalid signature stops preparation.

Install libarchive.so.13, liblzma.so.5 with the multithreaded decoder (XZ 5.4 or newer) and a C.UTF-8 locale on the managing host. ISM compiles an independent Crystal task on demand. It receives an open cache file, switches to a private root and network namespace, drops privileges, verifies SHA-512 and checks the stream again while extracting. Missing isolation stops the task.

The task reads XZ through Liblzma and tar through Libarchive. It rejects duplicate paths, traversal, privileged metadata, special devices and absolute or escaping links. It creates regular files exclusively and defers links. The openat2 fallback uses exclusive no-follow opens inside the private root only on kernels without that call. Sparse holes count toward logical size. The measured inventory must match before the tree is handed to the installer.

Two archives from one package can unpack together. They share up to six decoder threads. Each decoder has a 256 MiB limit, separate from file inventories and other process memory. The space check counts logical bytes. Filesystem overhead and available inodes can still prevent extraction. The cost of checking both the input and the stream buys detection of changes during decoding.

**First use.** Review the port's `PublicKey.inf` before accepting it. Its URL identifies the signing authority. The first successful verification trusts the public key delivered over HTTPS at that URL. To avoid relying on the first connection, preinstall an independently verified Ed25519 public PEM as `/var/lib/ism-catalogues/<id>/authority.pem` on the managing host. The identifier is the lowercase SHA-512 of the exact key URL without a newline. Keep the directory and key root-owned and writable only by root. Back up this state, including the generation record. A new host has no previous generation to compare. Changing the signing key requires independent administrator review.

#### Additional sources

A recipe can request exact files from the shared additions catalogue. An omitted `extract` leaves the file intact. An extracted archive must contain one top-level directory. Use `passes` and `option` to restrict a request. If both are present, both conditions must match.

```text
ADDITIONALSOURCES
    file: Gmp-6.3.0.tar.xz
    extract: true
    passes: Pass1 Pass3
```

The installer positions the resource during `prepare` for the selected passes.

```crystal
if option(name: "Pass1") || option(name: "Pass3")
    moveFile(
        path: additionalSource(file: "Gmp-6.3.0.tar.xz"),
        newPath: "#{sourcePath}/gmp")
end
```

A registered addition requires its matching port and security review. Requesting its archive does not install the package. Standalone files use the consuming software's catalogue authority. Installers can override `prepare`, `configure`, `build` and `prepareInstallation`. ISM manages retrieval, verification and extraction. Full worker isolation remains a separate development step.

### Running installers

Keep the host service account `ism` (UID and private GID 250, home `/var/lib/ism`) locked, without supplementary groups. Use `/usr/bin/false`, `/usr/sbin/nologin` or `/sbin/nologin` as its shell. Place authorised operators in `ism-admin` (GID 251). Check for conflicting IDs before provisioning either group. Keep the service group empty.

Install Bubblewrap with user namespace support, Crystal, setpriv and the libseccomp runtime (libseccomp.so.2) on the host. Use matching ISM sources, including the worker runtime. The new settings format requires a fresh configuration. The four architecture and vendor settings commands also accept lowercase names.

ISM compiles each analysed installer separately. Each phase starts a new worker and sends typed requests to the trusted runtime. The manager controls the publication sequence. ISM checks the signed cache before first use. Each phase opens a fresh descriptor to the same protected bytes. The manager sends a bounded binary plan through a private socket to a locally built runtime. The runtime accepts only known installer classes. It validates the compiler identity and checks signed installer cache entries before preparation. Changes to the worker or its effective security conditions invalidate saved build checkpoints.

Preparation can run ahead of the current package. ISM reserves subordinate ID offsets 0–3 for phases, 4 for FUSE and 5–8 for ELF inspection. To allow two private compiler workspaces, provide at least 13 exclusive IDs in both service ranges. The compilers use offsets 9 and 10 with cleared groups and no new privileges. Serial preparation uses the service account if the extra range is unavailable. Background preparation also requires filesystem and process isolation. Package installation remains sequential.

ISM leaves one physical core free, reserves 15% of memory (1–4 GiB), then budgets 2 GiB for current work and 2 GiB per background compiler. These are scheduling estimates. Unknown capacity disables advance preparation. Each compiler has its own Crystal cache. The installation task uses its own context and receives the plan over a private socket. It never starts a second command-line manager.

The trusted coordinator retains saved privileges for operations including workspace setup and checkpoint handling. Recipe workers run separately. ISM publishes a completed installer and signature together. An interrupted installation can reuse previously committed entries after verification. An incomplete entry is never launched. A failed runtime stops the affected installation and triggers descendant cleanup. Completed registrations and valid checkpoints remain available.


### Choose security protections

Run `ism security show` for an overview. Ask about a protection by name to read its description, default, host policy, target value and any pending change. No destination argument is needed for details.

```sh
ism security show dependencyintegrity
ism security show vulnerabilitychecks
ism security host
ism security target
```

![Preview of host and target fallback settings](.readme/SecurityPolicies.gif)

**Minimal defaults** keep dependency resolution and advisory-aware version selection active without requiring image tools on the live system.

| Protection | Default | Behaviour |
| --- | --- | --- |
| SourceAuthentication | Required | Authenticate the catalogue and verify SHA-512 before extraction. |
| InstallationSigning | Required | Sign installation evidence, including the recorded protections. |
| IntegrityChecks | Required | Authenticate installed records and verify selected resources. Use `ism security verify` for a full live check. |
| DependencyIntegrity | Disabled | Verify a dependency image or an authorised selection of files. AuthenticatedFuse, FsVerityFiles and VerifiedCopy offer reduced protection. |
| DependencyPreverification | Required | Read each protected image or file selection before use. Inactive for private copies and when dependency integrity is disabled. |
| VulnerabilityChecks | Automatic | Use available advisories for dependency choices and patch review. Report missing coverage. |
| CatalogueFreshness | Required | Require unexpired metadata. Automatic also refreshes and rejects expired metadata. Disabled permits expired signed catalogues with a warning. |
| FilesystemIsolation | Disabled | Use the verified dependency view for build commands. Without images ISM prepares private verified copies. |
| ProcessIsolation | Disabled | Use private PID, IPC and hostname namespaces for build commands and separate subordinate IDs for recipe phases. |
| NetworkIsolation | Required | Keep build commands off the external network. |
| ResourceRestrictions | Disabled | Use prlimit to cap processes per build UID at 4,096 and prevent core dumps. |
| SystemCallFiltering | Automatic | Probe Linux seccomp support before building. Restrict recipe workers and build commands. |
| IndividualCompilationPolicies | Disabled | Narrow the permitted calls for each external command with a reviewed CompilationPolicy.inf. |
| IndividualArgumentRestrictions | Disabled | Apply a command's narrower socket and memory limits. Requires individual compilation policies. |
| CompilationAnalysis | Disabled | Allow dedicated temporary policy builds with mandatory isolation and measurement. |
| CompilationMeasurement | Disabled | Count calls during external build commands. Required needs a working collector. Enabled measurement needs a working collector. |
| KernelDependencyVerification | Automatic | Require kernel checks or permit authorised userspace methods. Inactive when dependency integrity is disabled. |
| WorkspaceIntegrity | Automatic | Verify signed workspace inventories between compilation phases. |
| ElfInspection | Required | Inspect each binary in isolation. Libelf is preferred. Readelf requires a separate tools directory. |

```sh
ism security show sourceauthentication
ism security show cataloguefreshness
ism security host cataloguefreshness setState required
```

![Mirror policy details preview](.readme/MirrorSecurity.gif)


The first three protections and ElfInspection are mandatory. For configurable protections, `required` stops the operation if a prerequisite is missing. `automatic` allows missing prerequisites during discovery. A failed integrity check still stops the operation. `disabled` skips the optional protection. Requiring vulnerability checks needs a valid, unexpired SHA-512 pin in the host's `AdvisoryTrust.inf` and matching advisory data for every assessed package. The severity and response settings below control how ISM handles findings.

### Test compilation policies

Use a fresh configuration and installation database. Rebuild ISM with its matching sources and synchronise the updated ports. The first policies cover normal x86_64 builds of Zlib 1.3.1 (including Minizip), Make 4.4.1 and Bash 5.3.

```sh
ism security show systemcallfiltering
ism security show individualcompilationpolicies
ism security show individualargumentrestrictions
ism security host systemcallfiltering setState required
ism security host individualcompilationpolicies setState automatic
```

Review the permission changes in `ism plan resolve` before confirming. Automatic individual policies report uncovered versions and passes and use basic filtering for them. With required individual policies, every non-declarative build needs coverage. Keep individual policies automatic or disabled during bootstrap while the port collection is being measured. Set individual policies to disabled before disabling basic filtering.

When basic filtering is automatic, ISM reports a failed host probe before continuing without either filter. Required filtering stops the plan instead. The libseccomp runtime is a link dependency in both cases. Once a policy applies, invalid entries, missing command permissions and denied calls never trigger a retry with broader access. A SIGSYS exit can indicate a blocked call. Check the phase, command and build log. Exit status alone cannot identify the precise call.

ISM uses separate rules for the recipe process, tool lookup and workspace helpers. Build commands receive an argument list and a controlled environment. ISM does not interpret shell syntax or load login profiles. A build tool can still run its own scripts. They restrict namespace flags, socket families, file types and memory protections. With basic filtering enabled, commands can create Unix sockets only. ISM returns ENOSYS for an authorised clone3 attempt so compatible libraries can use the checked clone operation. The internal rules retain process exit and child reaping. Trusted publication runs separately.

### Review a port policy

Place `CompilationPolicy.inf` beside `Installer.cr`. Use PREPARE, CONFIGURE, BUILD and PREPAREINSTALLATION in that order. Local tools use their declared names. Other commands use the helper name without the run prefix and Command suffix. A named secondary build directory adds its key, as in `Make-Minizip`. Each entry has a command, optional option and passes filters, and a complete calls list. Only one entry may match a command in each phase.

Repeated uses of one command in a phase receive distinct identifiers such as `Make` and `Make.2`. Review each separately. After the calls list, a command can narrow its arguments with the following fields if the calls are present.

```text
    socket:
        domains: AF_UNIX
    mmap:
        protections: PROT_NONE PROT_READ PROT_WRITE
```

### Look up system calls

Open the SystemCalls-Main catalogue like any other port. Descriptions help explain the policy. They cannot change what ISM allows.

```sh
ism security syscall search socket
ism security syscall show 41
ism security syscall usage wait4
```

Numbers use the native architecture. For conflicting entries, specify `SystemCalls-Main:socket`. Usage reads signed grants for the selected installation. A grant does not establish that a call ran. A build without an individual policy has no such list.

### Measure a build

The **host** collects the measurements. A target setting takes effect when that system manages its own builds. Minimal leaves measurement disabled. Filtering remains independent.

![Compilation measurement details](.readme/CompilationMeasurement.gif)

Install the monitor on the host from the same checkout as ISM. These commands assume Linux x86-64, a C compiler and Linux development headers. Keep the helper and its directory under root control. Never set the setuid bit.

```sh
cc -O2 -Wall -Wextra ISM/Core/Measurement/Monitor.c -ldl -o ism-measure
sudo install -d -o root -g root -m 0755 /usr/lib/ism
sudo install -o root -g root -m 0755 ism-measure /usr/lib/ism/ism-measure
```

The host needs Bubblewrap, a writable cgroup v2 hierarchy with cgroup.kill and permission to create a child group. For eBPF, install libbpf.so.1 and provide tracefs at /sys/kernel/tracing with raw syscall events. The alternative needs /usr/bin/strace and permission to follow the isolated process. Installing these only on the target cannot cover an earlier host build.

```sh
ism security show compilationmeasurement
ism security host compilationmeasurement setState required
ism plan show
```

Review the pending changes before running `ism plan resolve`. By default the host tests eBPF first and tries strace for a recognised capability gap. If measurement is enabled and no authorised collector works, preparation stops. A failure after launch stops the measured command. ISM never reruns it with a weaker policy.

### Detect and test a compilation policy

Enable dedicated analysis on the host and use a working directory outside your port. Rebuild ISM and install the matching monitor first. Analysis needs an isolated worker, filtering, a working collector and authenticated dependencies already available. Missing dependencies stop the request. ISM does not install them during analysis.

```sh
ism security host compilationanalysis setState required
ism tools detectCompilationPolicy Yajl
ism tools showCompilationPolicyHistory Yajl
ism tools generateCompilationPolicy Yajl
ism tools testCompilationPolicy Yajl ./CompilationPolicy.inf
```

Detection runs preparation, configuration, compilation and staged installation. It checks staged files against the security map and records the result without publishing the build. Testing enforces the supplied policy, or the port policy when omitted. A failed test never retries with wider permissions. Dedicated analysis excludes kernel and declarative recipes.

Both commands accept these optional arguments.

| Argument | Scope |
| --- | --- |
| `withOption=NAME` or `withoutOption=NAME` | Change a selection for this run. Use `withOption=Pass1` for a declared bootstrap pass. |
| `withEachOption` | Include the baseline and vary one option at a time. |

Use `withEachOption` alone or with a declared pass. ISM shows the build count and asks before starting the series. For one build, omit it and specify any individual options you need.

History lists signed sessions under `/var/lib/ism-measurements`. Omit the software name to list all. To select a session, append its ID to the generation command. Otherwise review and confirm the latest compatible session. Use a complete detection or eligible measured build. Failed, incomplete and test sessions cannot generate policies.

Generation writes `CompilationPolicy.inf` in the current directory and asks before replacing it. Review calls across all measured configurations, including optional features and failed probes. Measurements alone cannot establish which permissions are necessary. The provider decides whether to include the file in a release. Generation never rebuilds or installs software.

### Local file transfers

[Compile ISM](#compile-ism) once on the build host. ISM compiles the transfer task with Crystal’s empty prelude on first use.

ISM checks the worker before compilation. Each file copy starts a fresh helper with an input and an output descriptor. The manager verifies the contents before replacing the destination. This requires Linux `close_range` and seccomp. Use a version of Bubblewrap supporting `--json-status-fd` for command supervision.

The installer fingerprint binds the policy to the reviewed recipe. Effective permissions are recorded with signed installation evidence and included in checkpoint validation. Recheck the policy after a recipe or toolchain change.

**Host changes** take effect after confirmation. **Target changes** are saved for the selected root. Review the current and requested values in the plan. The installation runs under the host policy. The target uses its own settings when it runs ISM.

```sh
ism security host dependencyintegrity setState automatic
ism security profile save Workstation host
ism security profile list
ism security profile show Workstation
ism security profile apply Workstation target
ism security target vulnerabilitychecks setState required
ism plan show
ism plan resolve
```

A profile copies protection settings only. It excludes keys, advisory pins and general system settings. Saving the target includes pending choices. Profiles are stored under `/etc/ism/security/profiles/`. Replacing or deleting one leaves applied snapshots intact. Omitted protections inherit defaults.

```sh
ism security target vulnerabilitychecks reset
ism security target reset
ism security profile delete Workstation
ism security history Bash
```

History reads the currently accepted signed generation. It describes the conditions recorded for that installation. It cannot establish that earlier builds were isolated or that all advisories were available. A later policy change does not rewrite previous evidence.

### Verify installed software

Run `ism security verify` to check every installed package or `ism security -v NAME` to check one. A failed check leaves the installed files untouched. Review the reported paths and the session log before reinstalling. Administrator edits to tracked configuration files can also appear here. Use `ism security audit` separately for known vulnerabilities.

ISM signs each `Integrity.inf` inventory with Ed25519 using OpenSSL 3. The signature covers the digest of `Information.inf`, file contents, symbolic link targets, hard-link groups, owners, groups, modes and readable persistent extended attributes, including ACLs, capabilities and SELinux labels where present. ISM keeps original configuration defaults and security maps in protected storage and verifies their digests against the signed inventory. The host keeps the temporary bootstrap key outside the target. After verification, ISM signs the records with a separate installation key. Keep the root-only state under `/var/lib/ism-integrity` with its installation when backing up the system.

The `ISM-Installation-5` format requires a fresh installation. Older installation records cannot be imported. Keep the installation identity, its generations and its protected objects together.

Build resources normally come from standard tool, library and header directories. An exceptional file or directory belongs in the consuming package’s `Information.inf`. For example, a package with a declared `Examples` option and an active dependency on the provider could request the following.

```text
ALLOWEDBUILDRESOURCES
    software: @Example-Main:Compiler
    path: /usr/share/compiler/templates
    option: Examples
```

Omit `option` for an unconditional request. Use literal paths without wildcards. ISM checks the request against the authenticated inventory of an active dependency.

#### Choosing a fallback

A protection describes what you want ISM to check. An implementation is the method ISM uses. For example, compilation measurement can use eBPF or strace. Inspect the host first. Target support stays unverified until ISM can check it on the target.

```sh
ism security host compilationmeasurement
ism security host compilationmeasurement setImplementation ebpf
ism security host compilationmeasurement setFallback equivalent
ism security target compilationmeasurement setState required
ism security target compilationmeasurement addAlternative strace
ism plan show
```

The default **Equivalent** permits a switch only when the replacement covers the requested guarantees. **Disabled** prevents switching. **Reduced** permits a weaker method for an automatic protection. Required protections still need every guarantee. A failed integrity check stops preparation. ISM never treats it as a missing feature.

Use `setImplementation automatic` to restore the usual order. A standby alternative adds its tools to the target plan when the protection is enabled. Use `removeAlternative strace` to remove that request. The host still needs its own tools.

```sh
ism security target setFallback equivalent
ism security target dependencyintegrity setFallback reduced
ism security target dependencyintegrity setFallback inherit
ism security target resetFallback
```

These examples first grant an exception, then remove it. **Inherit** follows future changes to the scope default. **resetFallback** restores Equivalent, clears every fallback exception in that scope and clears an incompatible VerifiedCopy or FsVerityFiles preference. Review pending target changes with `ism plan show`.

VerifiedCopy requires automatic dependency integrity, filesystem isolation and Reduced fallback. ISM checks the private copy during preparation. It lacks continuous block verification. If the cache runs out of space, free space on that filesystem and retry. ISM does not select another disk.

Use fresh settings, profiles and installation records for this format. Rebuild ISM, the measurement monitor and installation runtime from the same revision.

#### Verified dependency images

To require image preparation on the machine running ISM, use the command below.

```sh
ism security host dependencyintegrity setState required
```

ISM prefers [EROFS](https://docs.kernel.org/filesystems/erofs.html) and allows [SquashFS](https://docs.kernel.org/filesystems/squashfs.html) second. Both use Zstandard level 3 and restricted ELF inspection. The host needs the matching builder, filesystem driver with Zstandard and extended attributes, OverlayFS and private mount namespaces. Installing software on the target cannot supply missing host support.

#### Choose a dependency image format

Inspect the current order, then prefer SquashFS and allow EROFS second.

```sh
ism security host dependencyintegrity
ism security host dependencyintegrity setFormat squashfs
ism security host dependencyintegrity addFormat erofs
```

`setFormat` replaces the list. To allow EROFS alone, use `setFormat erofs`. To remove a format from a list of two, use `removeFormat squashfs`. Restore the default order with `setFormat automatic`. Use `target` for a pending change and review `ism plan show`. Profiles save the order. These controls leave the integrity setting unchanged.

ISM chooses the integrity method first. Within it, ISM tries permitted formats in order and checks their attachments. Disabled fallback limits selection to the preferred format. Direct file-backed mounting needs EROFS and fs-verity. SquashFS needs a loop device and cannot preserve POSIX access control lists. For a selection with these rules, ISM skips SquashFS before building the image. If no permitted method meets the policy, preparation stops.

| Format | Builder | Requirements |
| --- | --- | --- |
| EROFS | `mkfs.erofs` from Erofs-Utils | EROFS with Zstandard, extended attributes, access rules and security labels |
| SquashFS | `mksquashfs` from Squashfs-Tools with Zstd | SquashFS with Zstandard and extended attributes, LoopDevice |

Both formats rely on the selected verity method. Before publishing a cache entry, ISM checks the mounted tree against the authorised selection, including bytes, ownership, restricted modes, extended attributes and link relationships. Reuse checks the signed format and mounted metadata. Unexpected changes, invalid signatures and failed reads stop preparation. Each format consumes separate cache space.

**Example costs.** Three local runs with 837 files (53.83 MiB), four workers and Zstandard level 3 gave these medians. Measurements cover image creation alone. Peak RSS is the builder's resident memory, excluding the rest of ISM and the kernel cache.

| Format | Creation | Image | Peak RSS |
| --- | ---: | ---: | ---: |
| EROFS, 4 KiB | 0.94 s | 25.96 MiB | 64.85 MiB |
| SquashFS, 128 KiB | 0.09 s | 22.98 MiB | 71.82 MiB |

**Reduced protection.** VerifiedCopy checks the private tree before use and again before installation. It sets immutable flags where supported. The worker receives a read-only view. A temporary change between checks can escape detection. Copying and scanning take time and require space for uncompressed files. A memory-backed workspace can consume RAM or swap. Peak usage depends on the selection. Required integrity excludes this fallback.

#### Choose the verification method

| Method | Additional requirements | What Linux checks |
| --- | --- | --- |
| `dmverity` (preferred) | [Loop devices](https://man7.org/linux/man-pages/man4/loop.4.html) with `LOOP_CONFIGURE`, Device Mapper with the verity target, `dmsetup` and `veritysetup` | Blocks of the mapped image |
| `fsverityimage` | [fs-verity](https://docs.kernel.org/filesystems/fsverity.html) on the actual cache filesystem with 4096-byte verity blocks | Contents of the sealed image file |

For a kernel built from source, enable `CONFIG_FS_VERITY` if you plan to use fs-verity. The cache filesystem must also support it. ISM probes fs-verity using a disposable file in the cache directory. It needs no external fs-verity tools. With Equivalent fallback, ISM can switch between these methods if a recognised capability is missing. It makes that decision before a build, keeps the replacement while it remains available and retries your preference next transaction. An invalid signature, missing expected protection, failed read or insufficient space stops preparation. ISM never switches a running build to other mounts.

To try fs-verity first on a test host and keep full preverification, run the following commands after enabling dependency integrity.

```sh
ism security host dependencyintegrity setImplementation fsverityimage
ism security host dependencypreverification setState required
ism security host dependencyintegrity
```

Use `ism security host dependencyintegrity setImplementation automatic` to restore the default order. To prepare both methods on a target that prefers fs-verity, add `dmverity` with `ism security target dependencyintegrity addAlternative dmverity`. Review the target tools with `ism plan show`. A standby request prepares software. The fallback rule governs switching. Disabled fallback limits each method to its first compatible attachment.

#### Individual protected dependency files

Use this option in a test VM when you cannot mount images. Check that the cache supports [fs-verity](https://docs.kernel.org/filesystems/fsverity.html), 4096-byte blocks and [immutable attributes](https://man7.org/linux/man-pages/man2/FS_IOC_SETFLAGS.2const.html). ISM needs ELF inspection, private mounts and permission to set and clear immutable flags. This method requires no EROFS, OverlayFS, loop devices or device mapper.

```sh
ism security host filesystemisolation setState required
ism security host dependencyintegrity setState automatic
ism security host dependencyintegrity setFallback reduced
ism security host dependencyintegrity setImplementation fsverityfiles
ism security host dependencyintegrity
```

**Reduced protection.** Linux verifies regular file contents on reads. ISM authenticates the exact directory inventory before use and locks regular files and directories. A symbolic link's owner can still change through a privileged path. Continuous cryptographic protection of metadata and directory structure requires a verified image. Required integrity and Equivalent fallback exclude FsVerityFiles. Reduced can also permit VerifiedCopy, which lacks continuous content verification.

To keep the preferred image method, use `addAlternative fsverityfiles` in place of `setImplementation fsverityfiles`. A standby request alone cannot authorise a reduction. Use `target` for pending target changes and review them with `ism plan show`. Attachment choices apply only to images.

Each distinct selection gets its own signed cache directory. Identical selections can reuse it after verification. Overlapping selections can consume more disk space. A changed signature, inventory or immutable flag stops reuse. To return to the default order, set the implementation to `automatic` before restoring `equivalent` fallback.

### Choosing how to attach an image

ISM chooses the protection method first, then the first permitted attachment that works with it. DmVerity requires LoopDevice. FsVerityImage tries [FileBacked](https://docs.kernel.org/filesystems/erofs.html#file-backed-mounts) first, then LoopDevice. FileBacked needs `CONFIG_EROFS_FS_BACKED_BY_FILE` and a kernel that accepts an open image descriptor. ISM probes this interface at runtime.

To run without loop devices, choose FsVerityImage as above and run `ism security host dependencyintegrity setAttachment filebacked`. This allows only FileBacked. Required integrity stops preparation if no approved path works.

To prefer loop devices for FsVerityImage and allow direct mounts second, run both commands in order.

```sh
ism security host dependencyintegrity setAttachment loopdevice
ism security host dependencyintegrity addAttachment filebacked
```

Use `removeAttachment loopdevice` to exclude loop devices. Keep at least one attachment. Use `setAttachment automatic` to restore both in the default order. Selecting a single attachment replaces the list. These choices do not enable dependency integrity. Security profiles save the list. Replace `host` with `target` to stage a change and review it with `ism plan show`. The plan lists the implementation requirements from Implementations-Main. The target kernel and cache still need a runtime check.

#### Restricted ELF inspection

ISM checks executable files and shared libraries for dependencies and symbol versions. It records the interpreter, build ID and hardening flags in the authenticated installation record. These observations do not impose a new hardening policy. Version 5 records replace version 4. Use a fresh VM for testing. Existing version 4 records are rejected.

[Compile ISM](#compile-ism) and install the matching sources for the ELF inspector. The x86-64 host needs libseccomp, libelf.so.1, network namespaces and seccomp filtering. Reserve a matching exclusive range for ism in both /etc/subuid and /etc/subgid. Reserve 13 IDs in each range, including four inspection slots.

```bash
ism security show elfinspection
ism security host elfinspection setImplementation libelf
```

Each file gets a new process with a separate identity, restricted system calls and a private network namespace. ISM passes a sealed snapshot or a read-only descriptor to an unlinked temporary copy. Allow room for both the snapshot and the worker's in-memory copy. ISM reduces concurrency under memory pressure. The limits are 1 GiB per input, 16 MiB for a loader cache or reply and 30 seconds per worker.

The optional Readelf method runs a separate cross-check and costs extra startup time and temporary memory. To prepare it, create a private root-owned tree at /usr/lib/ism/elf-tools with an empty snapshot directory. Install trusted copies of readelf and ldconfig at its top level. Copy their dynamic loader and required libraries at their original absolute paths under that tree. Use regular files and directories owned by root without set-ID bits or group or world write access. Keep this tree updated with the host tools. This method also needs mount namespaces and tmpfs.

```bash
ism security host elfinspection addAlternative readelf
ism security target elfinspection setImplementation libelf
ism plan show
```

The alternative requires explicit authorisation. An inspection error stops the operation. Both paths use a bounded native reader for glibc loader caches. Readelf mode also compares the entries against isolated ldconfig output. Cache regeneration still uses ldconfig -X. Host tools must be available before building target providers.


#### Authenticated FUSE

Use this optional method when the cache filesystem lacks verity support and loop devices are unavailable. It needs neither an image builder nor OverlayFS. The Linux kernel handles mounting and caching. A separate, restricted ISM process uses low-level libfuse to serve verified data. This puts a userspace worker inside the trust boundary, so ISM classifies the method as **reduced**.

On the x86_64 build host, install libfuse 3 with its development files and libseccomp.so.2. Provide /dev/fuse, network namespaces, seccomp filtering and 13 exclusive subordinate user and group IDs for ism. [Compile ISM](#compile-ism) and install the matching sources for local FUSE compilation.

Starting from the default settings, enable the following only on a host where you accept userspace verification.

```sh
ism security show kerneldependencyverification
ism security host filesystemisolation setState required
ism security host dependencyintegrity setState automatic
ism security host dependencyintegrity setFallback reduced
ism security host dependencyintegrity setImplementation authenticatedfuse
ism security host dependencyintegrity
ism plan show
```

Use `addAlternative authenticatedfuse` in place of the preference command to retain the existing preference. Review all permitted reduced methods before proceeding. Use target for a pending target change. KernelDependencyVerification defaults to Automatic. Required excludes FUSE and private copies. Disabled removes the kernel requirement while retaining the selected method's checks. DependencyIntegrity Required also excludes this method.

ISM signs the inventory and salted SHA-512 Merkle root for one uncompressed container per exact selection. A new container must pass a complete check. Reuse checks the signature, selection and hash table again. Each phase gets a fresh worker. Each read served by the worker checks complete 64 KiB blocks before returning bytes. DependencyPreverification also scans cached content before use unless disabled. Unexpected changes or worker failure stop installation. Selections with extended attributes or ACLs are unsupported.

Budget uncompressed disk space plus 64 bytes per block for hashes, inventory space and temporary preparation space. The manager and worker each hold hashes and metadata in memory. The kernel file cache also uses memory. Repeated scans and fresh mounts can slow builds. Build checkpoints are skipped for FUSE.

**DependencyPreverification** starts at Required. Automatic also reads every protected file or image. Disabled skips the preliminary scan. ISM still authenticates the manifest, checks the selected live resources and establishes kernel verification for reads. Unused damaged blocks can then go unnoticed. Run `ism security show dependencypreverification` for details.

Each target signs its own cache records. ISM binds the method, format, resource selection, installation evidence, image length and verification parameters to a signed manifest. Both methods use SHA-512, a fresh 32-byte salt and 4096-byte blocks. ISM attaches the same open file it verified. Both FsVerityImage attachments share authenticated cache entries. The actual attachment is recorded in build history and checkpoint evidence. Older cache entries are rebuilt as needed. Installed files stay in place.

Each method has separate cache entries. ISM groups large selections into at most 400 layers and mounts them through read-only OverlayFS. It keeps active layers pinned, evicts unused images of the inactive method first, then the oldest remaining unused images. ISM targets a 15% cache limit and 10% free space. Free space on that filesystem if preparation stops.

Enable `FilesystemIsolation` to run build commands from this view. With images disabled ISM creates a temporary verified copy and needs additional space. A missing shell or unavailable bootstrap environment can prevent isolated builds. With filesystem isolation disabled, compilation retains access to the normal host or target tree.

ProcessIsolation uses the existing security settings. Required needs a trusted, writable cgroup v2 hierarchy with cgroup.kill for supervised operations. Automatic can use child supervision alone when group support is unavailable and the fallback permits Reduced. ISM reports the reduction. Disabled keeps child adoption, targeted signalling and storage cancellation active. Synchronise Implementations-Main for the ProcessContainment kernel requirements. CONFIG_CGROUPS alone does not guarantee the running host permits group creation.

The command adopts orphaned descendants. A worker joins its assigned group before executing. For example, a download can finish while the FUSE process serving compilation analysis keeps running. Only command shutdown scans all remaining children. During ordinary shutdown ISM allows three seconds for cleanup before escalating. A protected storage step has no forced deadline.

For `ProcessIsolation`, reserve a non-overlapping range of at least four subordinate IDs for `ism` in each of `/etc/subuid` and `/etc/subgid`. Each range must start at 65536 or above. ISM reuses the four slots across sequential installers. Resource restrictions require prlimit. Check the prerequisites before enabling these protections.

Start with a fresh installation database. Unsigned records from older builds cannot be verified. The generation check depends on the protected local state. Restoring that state together with the entire filesystem can also restore an earlier generation.

**Limits.** Treat ports, compilers, build scripts and downloaded source as trusted inputs. Permitted commands can execute other code. The analyser does not provide complete process, filesystem or network isolation. Independent approval of local security fixes remains open work. Test unfamiliar recipes and storage layouts in disposable systems.


## Decide how to handle vulnerabilities

ISM checks advisories supplied by your ports. A dependency can trigger a warning even when it is already installed and the plan would reuse it.

```sh
ism software Python-3.13.0 showvulnerabilities
```

![Python advisory with the affected version, severity and corrective releases](.readme/Vulnerabilities.png)

This example uses the test catalogue. Run `ism software Python showvulnerabilities` without a version to see each release separately. ISM lists the advisory under every affected release, even when several releases share the same identifier.

**Severity** rates the issue. **Status** tells you whether the selected release still needs a fix. The **minimum severity** sets the threshold for action, from low through medium and high to critical. The **policy** determines what happens next.

| Policy | What happens |
| --- | --- |
| `interactive` | ISM asks whether to continue. Declining stops the whole plan. Without an interactive terminal, ISM refuses the plan. |
| `strict` | ISM refuses the plan before compilation. |
| `permissive` | ISM warns and allows the plan to continue. |


For example, to block unresolved high and critical findings on the system, use the following settings.

```sh
ism settings host setsecurityseverity high
ism settings host setsecuritypolicy strict
```

Use `ism settings target` to explore the corresponding target settings. A flexible version request lets ISM look for a corrected release. An exact request keeps the specified version.

## Unified configuration

The installed software owns its configuration. An installer stages defaults. ISM compares the previous distribution, the live file and the incoming defaults. A port can identify an additional file without an interactive editor by declaring it in `Information.inf`.

```text
CONFIGURATIONFILES
    path: /root/.bashrc
```

For supported single-value settings, an explicit choice made through ISM stays pinned even if it equals the old default. For example, if you explicitly chose a timeout of 30 and a new release changes its default to 45, your choice stays at 30. Resetting the entry returns it to automatic management. ISM can recognise an outside change when the content differs. It cannot infer intent from an external edit that leaves identical bytes.

Modified files with ambiguous syntax, repeated entries, secrets or conditional sections require conservative handling. Check the live file when ISM reports a conflict. The original owner remains responsible for the configuration.

```sh
ism software searchconfiguration grub
ism software showconfigurationhistory
ism software Openssh showconfigurationhistory
ism software Openssh reviewconfiguration MaxAuthTries
ism software Openssh showconfigurationhistory all
ism software Openssh showconfigurationhistory MaxAuthTries
```

### Reviewing configuration changes

A first installation establishes the baseline. During upgrades, ISM compares the saved descriptor and distributed defaults with the incoming ones. The installation summary counts new changes. Run `showconfigurationhistory` (`-sch`) to see pending changes across installed software. Add a software name before the action to narrow the list. Use `all` to include reviewed changes and edit records, or supply a keyword for dated details.

Use `reviewconfiguration` (`-rc`) to acknowledge the displayed changes for one setting. If a name occurs in several places, use the qualified name ISM prints. Enter the exact path for file-level changes. Acknowledging leaves the live file, administrator preferences and default policy unchanged. Future changes appear again. Records travel with the installed software through upgrades.

Ports can mark an entry with `deprecated: true` or declare its previous keyword with `renamedFrom: OldName` in the same file and section. ISM tracks these events alongside additions, removals, changed defaults, types, constraints and descriptions. A rename records a relationship without rewriting administrator choices. Files without a descriptor use distributed checksums where available. ISM does not infer the meaning of unknown settings.

### Choosing an explicit value

How many authentication attempts should OpenSSH allow per connection? Search for the setting, check its current value and change it from the same interface you use for other installed software. ISM locates the file and validates the value against the port’s rules.

![ISM browses SDDM settings, changes and resets OpenSSH MaxAuthTries, and creates a Wget configuration file.](.readme/Configuration.gif)

```sh
ism software Openssh searchconfiguration MaxAuthTries
ism software Openssh setconfiguration MaxAuthTries 5
ism software Openssh searchconfiguration MaxAuthTries
ism software Openssh resetconfiguration MaxAuthTries
```

The OpenSSH descriptor requires an integer of at least one. Resetting returns control to the distributed setting or the descriptor default. An absent default removes the explicit setting.

```sh
ism software Openssh showconfiguration
ism software Openssh editconfiguration
```

Search matches keywords and descriptions. For a setting such as `Port`, select the server or client when prompted. The interactive editor supports Tab completion and previews changes before saving. Enter secrets only at the hidden prompt.

ISM saves the version’s `Configuration.inf` and security map at installation. Reinstall older packages if they lack the descriptor. When the provider permits a new file, ISM records it as belonging to the package. Resetting its last setting removes the generated file only if no other content remains. Review your changes before reloading the service.

### Requesting a change while staging a package

A configuration entry can opt into specific installer operations with an `operations` field. For example, add `operations: update` under a declared `Timeout` keyword to let the installer request the following change in `prepareInstallation`.

```crystal
requestConfigurationUpdate(
    path: "/etc/example.conf",
    keyword: "Timeout",
    value: "45")
```

The other operations are `addition` and `removal`. An addition requires a missing entry. Updates and removals require one matching entry. ISM checks the descriptor, phase, staged path and resulting syntax. It refuses secret, repeated and scoped entries. These requests affect the package’s own staged defaults. Publication still protects local choices. Cross-package requests remain disabled.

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

![Python security map with ownership, permissions and file patterns](.readme/SecurityMap.png)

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
| `ism settings host` | Explore settings for the host. |
| `ism settings target` | Configure the target independently, including build flags, parallel jobs and security policy. |

Run `ism` to list commands. For usage and examples, put `help` before the command you want to explore.

```sh
ism help software search
ism help kernel search
```


## Find your way around the source

Start with [Main.cr](Main.cr) and [MainLibraries.cr](MainLibraries.cr). The latter loads the Crystal parser and console extension, then imports [CoreLibraries.cr](CoreLibraries.cr) and adds the command handlers. The local installation runtime loads the core directly. Install both library files alongside the matching ISM sources. Each class or module has a directory matching its Crystal namespace. For example, [Software defaults](ISM/Software/Default/Default.cr) belong to `ISM::Software::Default`. Files that extend the same type stay together.

The command tree follows the same rule. [Software search](ISM/Option/Software/Search/Search.cr) lists matches and [Software show](ISM/Option/Software/Show/Show.cr) opens a single record. Both use the [shared terminal interface](ISM/Core/Interface/Interface.cr) for consistent spacing, colours and wrapping.
