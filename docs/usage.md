# WPM Usage Guide

WPM (Waughtal Package Manager) is a command-line tool for creating, building,
installing, removing, updating, and upgrading packages.

> [!NOTE]
> WPM is under active development toward its 1.0 release.

## Command syntax

```text
wpm <command> [options]
```

Running `wpm` without a command displays the version and command summary.

Show the complete command summary or task-oriented help for one command:

```text
wpm --help
wpm help install
wpm install --help
```

Both command-specific forms display the same narrow usage, description, and
example without initializing package-manager state.

Display WPM's version:

```text
wpm --version
```

`--version` includes the WPM version plus the bundled `minizip-ng`, `zlib-ng`, and
`libsodium` versions and commits:

```text
wpm --version
```

Use `--verbose` with a command to show detailed file-operation progress. It
may appear before or after the command:

```text
wpm --verbose build ./my_project ./dist
wpm build ./my_project ./dist --verbose
wpm --verbose install package.zip
```

Verbose output also reports whether WPM is running in managed or portable mode.

`wpm --version --verbose` also reports CPU vendor and brand, process architecture,
system logical processor and physical core counts, the process affinity processor
count, and usable instruction sets (including SSE/AVX or ARM features). Detection
uses WCRT 1.3.1; unavailable values are shown as unknown. Under emulation, the
architecture and instruction sets describe the executing process. Instruction
sets reflect operating-system support as well as CPU capabilities.
It also identifies whether compression/extraction kernels use SSE2 or scalar code.
The selected HTTPS backend and CA trust source are included as well. HTTPS uses
bundled Mbed TLS by default; see [bundled HTTPS](bundled-https.md) for private-CA
configuration, the optional URLMon backend, and legacy Windows limitations.

Repository-index downloads, package downloads, archive extraction, and indexed
package validation show byte progress without requiring `--verbose`. In an
interactive console, WPM updates a progress bar in place at most once
every 100 milliseconds. The bar uses the visible console width, grows or
shrinks when the window is resized, reserves the final column to avoid classic
`cmd.exe` line wrapping, and falls back to a compact percentage when the
window is too narrow for a useful bar. This uses console APIs available in
Windows XP. Extraction progress uses the total uncompressed archive
size; validation progress uses the total size of files covered by the signed
package index. When standard output is redirected or captured by a script, WPM
emits stable newline-delimited progress at most once every two seconds instead.
Both modes always report the start and final result, including fast operations
that finish before the next timed update.

Inspect the resolved executable and WPM locations without changing them:

```text
wpm --diagnose
wpm --diagnose --json
```

From 1.2.46, optional `--json` emits one newline-terminated UTF-8 document with
schema `wpm.runtime-diagnose.v1`. The shared runtime query supplies mode,
executable, data/package/cache/configuration locations, selected HTTPS backend,
and CA trust-source category. It does not open a configured CA file or probe
repositories, installed archives, deployment, or TLS connectivity. Relative
explicit data roots retain their existing native selection semantics.

`complete: true`, `status: complete`, and exit 0 mean this configuration view
was fully represented. Unavailable locations or an invalid backend produce
`status: partial` and exit 1; unavailable or invalid-UTF-8 fields are null.
`serialization_issues` counts fields that could not be safely represented.
Paths use the shared secret redaction; CA-file paths are omitted. This optional
view does not migrate native path encoding or certify operational health.

Valid JSON invocations contain no color, progress, prompts, human text, stderr,
managed initialization, or logs. `--offline` and `--dry-run` are accepted but the
query is always read-only. Repeated machine-mode flags, incompatible options,
operands, and `--verbose` fail before initialization with ordinary usage errors.
Global color policy remains accepted. Existing human output and exit semantics
remain unchanged. The proposed 2.0 `wpm.output.v1` envelope remains separate.

## Commands

### Initialize a package

```text
wpm init [package_name]
```

Initializes a package in the current directory and creates the `.wpm`
directory when needed.

When no package name is supplied, WPM uses the current directory name. Provide
a package name to override it. Package names may contain letters, numbers,
`.`, `-`, and `_`.

```text
wpm init
wpm init my-package
```

WPM creates any missing package-support files. It is safe to rerun and does
not overwrite existing files.

### Build a package

```text
wpm build <source_dir> [output_dir] [--no-index]
```

Recursively compresses the contents of `source_dir` into a ZIP package. The
package is named from `.wpm/package.txt` metadata:
`<name>-<arch>-<version>.zip` for release packages and
`<name>-<arch>-debug-<version>.zip` when `debug=true`. It is written to the
current directory unless `output_dir` is supplied.

By default, WPM updates `.wpm/index.csv` with file sizes and BLAKE2b file
signatures before creating the ZIP archive. Use `--no-index` to skip updating
the package index during the build.

Examples:

```text
wpm build ./my_project
wpm build ./my_project ./dist --no-index
```

### Install packages

```text
wpm install <package...> [--allow-unsigned]
```

Installs one or more packages:

```text
wpm install ./dist/my_project.zip
wpm install ./dist/pkg1.zip ./dist/pkg2.zip
```

For each ZIP package, WPM extracts into
`%ProgramData%\WPM\temp\<archive-name>`, where `<archive-name>` is the ZIP
file name without `.zip`. When the package contains `.wpm/index.csv`, WPM
verifies each indexed file's size and BLAKE2b signature before it runs the
package's `.wpm\install.cmd`. Installation fails if extraction, verification,
or the install script fails.

Install, removal, and upgrade script output is streamed live to the terminal
and simultaneously written to a unique log under
`%WPM_DATA_DIR%\logs\scripts`. WPM prints the log path when the script starts.
On an interactive console, WPM requests color from commands using the common
`FORCE_COLOR` and `CLICOLOR_FORCE` conventions unless `NO_COLOR` is present.
ANSI color is passed through on modern consoles and translated to Win32 console
attributes on Windows XP. Terminal-control sequences are removed from the
stored log, which remains readable plain text. Commands that color exclusively
through direct Win32 console calls cannot transfer those attribute changes
through a captured output pipe; such commands must emit ANSI to preserve color.
If a script fails, WPM repeats the path, prints the originating repository URL
when it is known, and prompts the user to create a GitHub issue with the log.
Locally installed and older packages without recorded repository information
instead identify the URL as unavailable and direct the user to the maintainer.

After a successful installation, WPM saves a copy of the ZIP archive as
`%ProgramData%\WPM\packages\<archive-name>.zip`. The staging directory is
removed after every installation attempt. The install script controls where
the package deploys software; WPM does not impose a deployment location.

### Find and stop processes using upgrade files

Install scripts can query the existing destination files before overwriting
them. Pass exact file paths, including any deployed EXEs, DLLs, or data files:

```bat
wpm file-processes ^
  "C:\Program Files\Example\example.exe" ^
  "C:\Program Files\Example\example.dll"
```

Output contains one line per affected process: PID, a tab, and application name.
Listing does not stop applications. To forcibly terminate ordinary applications
and wait for them to exit, explicitly add `--kill`. Unsaved application data can
be lost. For example, in `.wpm\install.cmd`, before copying the new files:

```bat
"%WPM%\wpm.exe" file-processes ^
  "%ProgramFiles%\Example\example.exe" ^
  "%ProgramFiles%\Example\example.dll" --kill
if errorlevel 1 exit /b 1
rem Copy the new version only after the command succeeds.
```

`--dry-run` lists the processes without terminating them, even with `--kill`.
Missing destination files are ignored. Directories, wildcard paths, invalid
options, query errors, access failures, exit timeouts, and remaining file users
after termination produce a nonzero exit code. A successful listing returns zero
whether or not it finds processes. Use `--` before paths beginning with `-`.
All paths are validated before any process is terminated. PID creation times
are checked to avoid terminating a process that reused an exited process's PID.
Services, Explorer, critical processes, and the querying WPM process and its
ancestors are refused
in kill mode; manage services with their service lifecycle commands. Permission
to terminate other users' applications may require elevation.

On Windows Vista and newer, discovery uses Windows Restart Manager. Windows
2000/XP automatically use the legacy backend when Restart Manager is unavailable.
`--legacy` explicitly selects that backend on newer systems for diagnostics.
It scans loaded EXEs/DLLs with Tool Help and disk-file handles with dynamically
loaded NT handle-table queries. File handles are compared by volume/file ID,
including files opened without sharing; the scan does not query pipe names.
Kill mode checks service PIDs with the Service Control Manager and refuses to
proceed if that protection cannot be initialized. Known system images and
available critical-process flags add legacy system-process protection.

The legacy scan covers processes accessible to the caller. It warns when access
or architecture limits prevent full inspection. Use an elevated WPM matching
the native OS architecture: a 32-bit process cannot enumerate 64-bit modules.
Inaccessible processes, kernel drivers, and arbitrary memory mappings can still
hold files. A zero exit status does not certify that replacement will succeed.
The command does not restart applications. Discovery is a snapshot: applications
can reopen files afterward, so the install script must check copy errors.
It does not create WPM package or data directories. See the
[legacy validation procedure](file-processes-legacy.md) for native smoke tests
and the remaining Windows 2000/XP verification work.

### Copy a payload folder during installation

Use `copy` to deploy a folder's **contents** into the exact destination folder:

```bat
wpm copy "C:\Staging\Example" "C:\Program Files\Example" --recursive
```

`-r` is equivalent to `--recursive`. Subfolders and empty directories are
included. Existing destination files with matching relative paths are
overwritten; destination-only files are retained. The command does not add an
extra source-folder name beneath the destination. A directory source requires
`-r` or `--recursive`; a single file can be copied without either option. For
a single file, an existing directory destination receives the source basename;
otherwise the destination is the exact new filename. Missing parent directories
are created after confirmation.

WPM validates the complete source tree, displays the copy plan and lists
applications using destination files. By default it asks `[y/N]` before stopping
those applications and copying. Enter `y` or `yes` to proceed. Empty input,
end-of-input or any other answer cancels with a nonzero exit status and no
termination or copying. Forceful termination can discard unsaved work.
`--kill` is accepted to express explicit installer intent but still prompts.

Use `--yes` or `-y` to authorize both application termination and overwriting
without a prompt in an unattended installation script:

```bat
"%WPM%\wpm.exe" copy ".\payload" "%ProgramFiles%\Example" -r -y
if errorlevel 1 exit /b 1
```

`--dry-run` displays the plan and affected applications without prompting,
stopping processes or creating/copying files, even with `--yes` or `--kill`.
`--legacy` selects the Windows 2000/XP file-user backend for diagnostics;
the same backend is selected automatically when Restart Manager is unavailable.
The service, critical-process, self and ancestor protections described above
also apply to `copy`. The command creates no WPM package/data directories.

Overlapping source/destination trees, same-file hard links, reparse points
(including directory junctions and symbolic links) in either path, wildcard,
device/stream paths, ambiguous names and file/directory conflicts are rejected
before termination. Existing 8.3 aliases are expanded for overlap checks.
Paths must fit `MAX_PATH`; a plan is limited to 65,536 entries and 128 directory
levels. The planned names/types are checked again after confirmation; a changed
plan requires a new invocation. File contents and permissions can still change
after inspection, so actual copy failures return nonzero. Copies are not atomic:
earlier files and directories can remain after a later failure, and stopped
applications are not restarted. Directory ACLs/timestamps are not mirrored.
Windows 2000/XP execution remains unverified; the legacy limitations above apply.

### Package trust during installation

Signed packages are validated against a trusted signing key before their
installation script runs. Unsigned packages are rejected by default. For a
known development or legacy package, use `--allow-unsigned` to proceed; WPM
displays a warning for each unsigned package it installs:

```text
wpm install ./dist/legacy-package.zip --allow-unsigned
```

Named installation accepts exact architecture and version selectors:

```text
wpm install example --arch x86 --version 2.4.1
```

Selectors are not accepted with a local ZIP path because its metadata already
defines its identity.

### Verify packages without installing

```text
wpm verify <package...>
```

Validates each package's trusted Ed25519 signature, complete package index,
payload, and metadata without running installation scripts or retaining the
archive. The default mode uses managed verification staging and rejects
unsigned packages.

```text
wpm verify ./dist/my_project-any-1.2.3.zip
```

### Read-only archive verification (1.2.38)

```text
wpm verify ./dist/my_project-any-1.2.3.zip --read-only
wpm verify ./dist/legacy-package.zip --read-only --allow-unsigned
```

The optional mode validates ordinary filesystem/UNC archives against existing
trust without managed initialization, staging, extraction, scripts, logs, trust
changes, or prompts. It checks paths, CRCs, index hashes/completeness under the
existing signature/index rules, and existing package metadata syntax. Unknown,
revoked, or invalid signed keys fail; `--allow-unsigned` cannot bypass a bad
signed archive. Unsigned input requires that explicit flag and the existing
explicit-data-root/elevated authorization rule. The flag is rejected without
`--read-only` before initialization.

Multiple archives and verbose placement are supported. Verification stops at
the first failure and returns 1; all verified inputs return 0. No archive is
retained or deployed. This checks current archive integrity/trust, not candidate
eligibility, external deployed software, authenticated recovery state, or safe
script replay. Generic metadata validation retains existing version/architecture
rules rather than adding repository-selection constraints.

Read handles deny source writes/deletion while validation runs. Leaf reparse
points, directories, device namespaces, and non-disk inputs are rejected, and
file identity is rechecked before success. Keep parent paths/namespace mappings
stable; this is not a sandbox against uncooperative directory or volume changes.
Filesystem/UNC reads use the caller's Windows access and may involve OS network
access. The command adds no WPM web retrieval. Default staged verification and
its trust workflow remain unchanged.

Signature envelopes require a numeric root version exactly equal to one in
both staged and read-only modes. Decimal/exponent equivalents such as `1.0` and
`10e-1` remain supported; prefixes like `10`, values merely rounded to one,
and a version found only in nested metadata do not declare the supported schema.

The authoring fixture also exercises this public command with an absent data
and external-log root, multiple archives/options, unknown/trusted/revoked keys,
unsigned opt-in, payload hash tampering, unindexed content, a locked source,
a symbolic leaf when supported, invalid shapes, and no script execution. Full
snapshots prove read-only calls preserve existing state and absent roots.

### Remove packages

```text
wpm remove <package...>
```

Removes one or more packages:

```text
wpm remove my-project-any-1.2.3
wpm remove my-project-any-1.2.3.zip
```

The argument identifies a retained archive in
`%ProgramData%\WPM\packages`; use the archive name to remove one exact package
version. WPM stages and verifies that archive, runs `.wpm\remove.cmd`, then
deletes the retained archive and its installation record after the removal
script succeeds. If the archive is missing, restore a verified copy before
retrying removal. The staging directory is removed after every attempt.

### Update the package index

```text
wpm update
```

Refreshes configured repository indexes, then reports installed package
identities for which a newer eligible version is available. Installation
records live under `installed` in the WPM data directory. `update` migrates
readable legacy archives into that directory, and those records survive loss of
the archive. Use `upgrade` to download, verify, and install a newer package.

Install and upgrade reuse valid cached web indexes even after they age; run
`wpm update` when you want fresh package metadata. A missing or invalid web
index may be fetched on first use. Local indexes are read directly. Latest WPM
resolution skips previous-release links; `--version` on a WPM install/upgrade
enables historical lookup. General-purpose linked package repositories remain
available. Explicit update refreshes current metadata without walking WPM-only
release history.

Repositories may be secure HTTPS URLs or local directory paths:

```text
wpm repo add https://packages.example.test/releases
wpm repo add C:\packages\repository
wpm repo add .\repository --priority 10
wpm repo list
wpm repo update --offline
```

Relative paths are resolved against the current directory when `repo add` runs
and stored as drive-qualified absolute paths. This keeps the repository stable
when later commands run from another directory. A local repository uses the
same version-1 `index.json`, package selection, signature verification, and
trust policy as HTTPS repositories. WPM only reads the source and atomically
copies indexes and selected archives into its own cache, so read-only local
repositories are supported. Local access remains available with `--offline`.
UNC/SMB paths, `file://` URLs, device paths, and plain HTTP are not enabled by
this release.

### Upgrade packages

```text
wpm upgrade <package...> [--arch <any|x86|x64|arm64>] [--version <semver>]
wpm upgrade --all [--arch <any|x86|x64|arm64>] [-y|--yes]
```

Upgrades one or more packages:

```text
wpm upgrade pkg1 pkg2
wpm upgrade pkg1 --arch x86 --version 2.5.0
wpm upgrade --all
```

An `--all` upgrade prints the complete proposed version changes and prompts
once before making changes. Pass `-y` or `--yes` for unattended operation; the
plan is still printed.

Without selectors, WPM upgrades every installed architecture of each named
package when an exact-architecture newer candidate is available. Upgrade never
uses an `any` candidate for a specific installed architecture and never
performs an implicit downgrade. Prior retained archives remain available for
version-specific removal and audit.

When WPM upgrades itself, it validates the candidate, launches the candidate
`wpm.exe` from `cache\self-upgrade`, and exits. The cached process inherits the
caller's output streams when output is redirected, reporting when it is waiting
for the original process, when installation begins, and its final result.
In an interactive console, completion runs in the background and records its
result in the output log, leaving the command prompt usable without pressing
Enter again. This allows a managed Program Files installation to be replaced
safely.
The original command reports the self-upgrade as `scheduled` and prints the
path to a persistent output log. The completion process records installation
script output and the final `upgraded` or `failed` result in that log.
With `--verbose`, the scheduling output also identifies the invoking process,
the independent completion process, and the process ID the completion process is
waiting for before it replaces the installed executable. Verbose mode continues
through the completion handoff, including the final upgrade install script.
Verbose package installation, upgrade, and removal output likewise identifies
the WPM process, the launched package-script process, and which process WPM is
waiting for. This makes a stalled package script inspectable from another
terminal or Task Manager. After ten seconds, and every thirty seconds
thereafter, verbose output reports how long the script has run, its visible
direct child processes, and a ready-to-run `tasklist` debugging command.
WPM's own setup script also announces each persistent environment and registry
phase, so its self-upgrade log identifies the operation active during a stall.
In verbose mode it records each registry key, value name and type, safe intended
data, Path update decision, and `reg.exe` exit code. Package scripts receive
`WPM_VERBOSE=1` while verbose diagnostics are enabled.
If the persistent Path already contains a WPM entry, setup leaves the value
untouched and avoids an unnecessary system-registry write.

Prerelease candidates are disabled by default. Configure the global policy or
a package override with:

```text
wpm config set prerelease true
wpm config set prerelease true --package example
wpm config get prerelease --package example
wpm config unset prerelease --package example
```

Repository catalog entries are limited to 288 by default. Set an installation's
limit to any value from 1 to 4096, inspect it, or restore the default. The
setting is stored in `config/repository-limit.txt` under the WPM data root.

```text
wpm config get repository-limit
wpm config set repository-limit 512
wpm config unset repository-limit
```

## Package layout

The `wpm init` command creates the following files inside the package's `.wpm`
directory:

```text
.wpm/
|-- package.txt
|-- index.csv
|-- wpmignore.txt
|-- install.cmd
`-- remove.cmd
```

### `package.txt`

Contains package metadata:

```ini
name=my-package
version=0.1.0
arch=any
debug=false
description=
tags=
license=
build_date=
repo=
homepage=
maintainer=
```

Only `name`, `version`, and `arch` are required. Descriptive fields may be
omitted or left blank. WPM supports these optional informational fields:

| Field | Meaning | Example |
| --- | --- | --- |
| `description` | Short package summary | `Command-line image converter` |
| `tags` | Comma-separated discovery labels | `cli,images,windows` |
| `repo` | Upstream source or Git repository URL | `https://example.org/app.git` |
| `homepage` | Project website or documentation | `https://example.org/app` |
| `license` | License name or SPDX expression | `MIT OR Apache-2.0` |
| `maintainer` | Package maintainer name/contact | `Example Team` |
| `build_date` | Author-supplied build date | `2026-11-12` |

Each value is a single UTF-8 line of at most 1023 bytes; control characters
are rejected. Leading/trailing whitespace is trimmed in `package.txt`.
Tags use the same string representation in `package.txt` and catalog JSON.
WPM preserves authored tag spelling/order and does not interpret tags as
dependencies or version selectors. Links are displayed as metadata and are
never fetched or executed. Unknown extension fields remain uninterpreted.

`wpm repo add-package` and `wpm repo index` copy nonempty descriptive fields
from validated archives into schema-1 catalog entries. `wpm show`, `wpm list`,
and `wpm list --available` display them, including in their `--json` records.
Absent/blank fields are omitted from query JSON and generated catalog entries.
Catalog metadata is informational; queries do not certify archive signatures.

### `index.csv`

Tracks packaged files and their checksums:

```csv
filename,size,hash,algorithm
```

### `wpmignore.txt`

Lists files and directories that should not be indexed when building a
package. The generated file initially excludes `.wpm/`, `*.log`, and `build/`.
WPM still indexes `.wpm/package.txt`, `.wpm/install.cmd`, `.wpm/remove.cmd`,
and `.wpm/wpmignore.txt`; `.wpm/index.csv` is not indexed.

### `install.cmd` and `remove.cmd`

For directory-based applications, put deployable files beneath a top-level
`payload` directory and keep `.wpm` beside it. On a single Windows volume,
`install.cmd` can rename `payload` into its final location instead of copying
every file. Do not rename the staging root: WPM owns it and the running script is
located there. Installation scripts should move an existing destination aside,
restore it on failure, and fall back to copying when the destination is on a
different volume.

Windows command scripts that define how the package is installed and removed.
The generated scripts are templates for package authors to customize.

## Installing WPM itself

The latest GitHub Release includes `install.ps1`, a Windows PowerShell
2.0-compatible bootstrap that selects the native release package, verifies its
signature, and runs `setup.cmd`. It defaults to machine scope; pass `-User` for
a per-user installation. The script can use a TLS 1.2-capable `curl.exe` on
Windows XP because the unmodified XP HTTPS provider cannot connect directly to
GitHub's current TLS endpoints. The exact download commands are maintained in
the project README.

`setup.cmd` detects whether it is elevated. An elevated process installs a
built `wpm.exe` into the native architecture's Program Files directory (using
`%ProgramW6432%` when applicable), creates the machine-level `WPM` variable,
and adds `%WPM%` to the machine-level `Path`. A non-elevated process installs
per-user instead. Windows XP and other NT 5.x systems predate UAC and default
to a machine-wide installation; run setup from an administrator account. Open
a new shell after installation:

```text
setup.cmd bin\x86\Debug\wpm.exe
```

When elevation is unavailable, setup selects user scope automatically; `--user`
can also be used explicitly. User scope installs WPM under
`%LocalAppData%\WPM`, configures user-scoped `WPM`, `WPM_DATA_DIR`, and `Path`
entries, and can be removed with the matching command:

```text
setup.cmd --user bin\x86\Debug\wpm.exe
remove.cmd --user
```

`remove.cmd --keep-data`, optionally followed by the scope, removes the program
and its environment entries but leaves the data directory. The WPM package uses
it, so `wpm remove wpm-<arch>-<version>` leaves WPM's data in place.

Without it, `remove.cmd` recursively removes the selected installation and data directories,
including retained archives, configuration, trust, audits, and internal logs.
It updates the selected scope's persistent environment entries; it does not
run all package removal scripts. Save required state outside both deletion roots
first. See [data lifecycle and backup/restore](lifecycle-data.md). Both scripts accept the `WPM_INSTALL_DIR`, `WPM_DATA_DIR`, and
`WPM_ENVIRONMENT_REGISTRY_KEY` environment variables as explicit overrides for
automation and testing.

## Building WPM from source

WPM is a C99 project built with CMake. On Windows, the included presets use
TinyCC, WCRT 1.3.1 or newer, and Ninja. Microsoft C compiler builds are not
supported.

The x86/x64 presets also use Clang to compile the three BLAKE2b SIMD kernels;
set `WPM_SIMD_CLANG` to its executable if automatic discovery fails, or use
`-DWPM_BLAKE2B_SIMD=OFF` to build without it. CPU detection selects AVX2,
SSE4.1, SSSE3, then scalar, with AVX2 also gated on OS XSAVE support and the
enabled SSE/AVX state in XCR0. ARM64 uses scalar BLAKE2b. The selected backend
is printed during hashing initialization with `--verbose`.

Compression and extraction additionally use TinyCC-compiled SSE2 kernels when
WCRT reports CPU/OS support. These require a TinyCC package with SSE2 intrinsic
support (tested with `0.9.28-rc.1448+72495402`). Disable them
with `-DWPM_ZLIB_SSE2=OFF`. ARM64 and CPUs without usable SSE2 retain scalar paths.

```powershell
cmake --preset x86-debug
cmake --build --preset build-x86-debug
```

The resulting executable is located under `bin/x86/Debug/`.

Archive compression defaults to zlib-ng level 2 with 1 MiB streaming buffers.
Builds can tune these independently with
`-DWPM_ZLIB_NG_COMPRESSION_LEVEL=<1..9>` and
`-DWPM_ZLIB_NG_BUFFER_KIB=<32..32768>`.

WPM's displayed version is generated from Git during each build. An exact Git
tag, such as `1.0.0`, becomes the version. Otherwise, WPM displays the
SemVer-compatible development version
`<last-tag>-dev+<commits-since-tag>.<short-commit>` and appends `.dirty` when
tracked files have uncommitted changes. A repository without any tags uses
`0.0.0` as the development-version base.
GitHub builds fetch submodule tags before generating this information, so the
reported `minizip-ng`, `zlib-ng`, and `libsodium` versions use their exact dependency
tags.
CI also compares each pinned submodule commit with the latest GitHub release.
When a newer released tag contains the pinned commit, the workflow emits a
non-blocking dependency warning with the pinned and available versions. All
dependency freshness warnings are collected in the GitHub Actions job summary;
a warning-free check records an explicit clean result there instead. Verification
build output is also retained as `verification-build.log`; compiler, linker, and
CMake warning lines are collected into a collapsible section in the same job
summary for each architecture.

Pushing a Git tag runs the Release workflow. After the verification suite
passes, the x86 Debug WPM executable packages the Release executables for all
architectures and publishes `wpm-x86-<version>.zip`, `wpm-x64-<version>.zip`,
and `wpm-arm64-<version>.zip` to the GitHub Release for that tag. The protected
`release` environment supplies the durable release signing key, and every
finished archive must pass `wpm verify` with `release_keys/wpm-release.public`
before publication.

## Running tests

The checked-in test cases exercise version reporting, package initialization,
ZIP builds, ZIP installation, and package index signature verification against
the freshly built executable:

```powershell
cmake --build --preset build-x86-debug --target check
```

The suite creates uniquely named temporary files and removes them when it
finishes. The x86 debug preset also writes LaTeX execution evidence and test
reports to `bin/x86/Debug/`, so the executable, debug symbols, and reports can
be uploaded as one build artifact.

Generate only the LaTeX reports without running the final CTest pass:

```powershell
cmake --build --preset build-x86-debug --target test-reports
```

Debug verification builds do not produce distributable packages. Signed,
architecture-specific packages are built from Release executables only by the
tag-triggered Release workflow.

When `pdflatex` is available, the standard `check` and `verify` targets generate
PDF reports before evaluating the collected test status. This preserves reports
for failed test runs. Without `pdflatex`, they generate LaTeX reports instead.
The `test-report-pdfs` target can also be used to request PDFs directly.

### CMake presets

The checked-in presets provide the supported TinyCC/WCRT configure, build, and
test entry points.

Useful local presets:

- Configure: `x86-debug`
- Configure with report targets enabled: `x86-debug-reports`
- Build executable: `build-x86-debug`
- Run tests and build LaTeX/PDF reports: `verify-x86-debug`
- Test all cases through CTest: `test-x86-debug`
- Test one case through CTest: `test-tc-0001-x86-debug` through
  `test-tc-0007-x86-debug`

## Operation plans and dry-run (1.2.11)

Existing 1.x command defaults are preserved. Install, remove, and selected
upgrade continue without a new lifecycle confirmation prompt. Upgrade-all keeps
its existing summary and confirmation; `--yes`/`-y` bypass that prompt. Normal
signature validation retains its existing interactive unknown-key trust flow.
Package/index/signature formats and supported runtime platforms are unchanged.

Add `--confirm` to install, remove, selected upgrade, or upgrade-all for an
immutable operation plan and explicit approval. Plans show identity, architecture,
version transition, source/input, trust, controlled roots, scripts, retention,
and deferred completion. Archive and package/trust/configuration state changes
invalidate approval. Empty input and EOF cancel; invalidated plans fail. This
opt-in mode requires known trusted keys; add independently verified keys with
`wpm trust add` before planning. Uncached web inputs have separate preparation
approval before cache writes, followed by deployment approval after validation.

Add `--dry-run` to the same lifecycle commands to validate and print the plan
without writes, scripts, downloads, or handoff. Local sources are read directly;
web inputs must already be cached. No data root or external log is created.
Unsupported mutating commands and contradictory `--dry-run`, `--confirm`, or
`--yes` combinations fail before initialization.

```text
wpm install package
wpm remove package-any-1.0.0
wpm upgrade package
wpm upgrade --all --yes
wpm install package --confirm
wpm upgrade --all --confirm
wpm install .\package-any-1.0.0.zip --dry-run --allow-unsigned
wpm upgrade --all --dry-run --offline
```

I-02's 2.0 alpha demonstrated confirmation by default. The maintainer requested
compatible 1.x delivery, so the stable backport enables the new contract only
through these explicit options. Broader 2.0 default changes remain proposed.

## Required dependencies

Declare required packages in `.wpm/package.txt`, one minimum per line:

```ini
depends=libfoo>=1.0.0
depends=libbar>=2.1.0
```

A requirement may include an optional repository hint:

```ini
depends=libfoo>=1.0.0;repo=https://example.org/packages
```

If installed packages and configured catalogs cannot satisfy the requirement,
WPM offers to add the hinted repository, refresh indexes, and search again.
`-y` / `--yes` accepts this automatically; declining or end-of-input fails the
requirement before package scripts run. The repository remains configured even
if the retry fails. Existing compatible packages do not trigger the hint.
HTTPS and filesystem repository locators use the normal repository rules;
plain HTTP still requires explicit repository configuration with
`--allow-insecure-http`. Offline and dry-run resolution only report the hint:
add the repository and update separately before retrying those modes.

Versions must use complete SemVer. Repeated declarations are combined; upper
bounds, comma ranges and alternative providers are rejected. The combined
metadata is limited to 1023 bytes including newline separators.

Repository installs, ZIP-path installs and repository upgrades resolve these
requirements transitively. Compatible retained installed metadata satisfies a
requirement; otherwise WPM selects the highest eligible repository version,
preferring the parent's architecture over `any`. Prerelease settings apply to
new selections. `any` parents use WPM's target architecture for dependencies.
Insufficient retained versions use the upgrade lifecycle for matching
architectures. Retained archives describe WPM state; they do not prove that
externally deployed files are still present.

Dependencies appear before their parents in the normal approval plan. Shared
dependencies are installed once. `--dry-run`, `--offline`, `--allow-unsigned`
and confirmation apply to all graph members. Web dependencies must already be
cached for a dry-run. Cycles, unavailable requirements, incompatible earlier
selections and graphs above 64 selected packages fail. Required WPM upgrades
must be performed explicitly first. A failing dependency stops its parent;
completed scripts are not rolled back. Removal does not enforce reverse
relationships. Existing packages without `depends` lines retain their behavior.
