# Installation

Kite ships as one `kite` command. On Linux x86-64 it compiles with its own code generator (`--backend native`, the default): **no clang, no LLVM, no linker and no libc are needed**. Other targets (Windows, macOS, AArch64, RISC-V, WebAssembly) and programs linked with C libraries still use clang and LLVM.

## From the release archive (Linux x86-64)

```sh
tar xzf kite-1.1.0-linux-x64.tar.gz && cd kite-1.1.0-linux-x64
./install.sh
```

The installer shows the license and installs nothing until you type `yes`. It then asks what to install (compiler, standard library, community pieces, documentation, examples), where (default `~/.local`), whether to add `<prefix>/bin` to your `PATH`, and shows a summary to confirm. Before it writes anything it checks every file against `SHA256SUMS`.

```sh
./install.sh --list                                        # the components
./install.sh --accept-license --yes --components compiler,std --prefix /opt/kite   # no questions (the flag is your acceptance)
./install.sh --uninstall --prefix ~/.local                 # remove exactly what was installed (install-manifest.txt)
```

`scripts/make-installer.sh` builds the archive from a checkout (the shipped compiler is built natively, twice, and both binaries must be identical).

## Linux

```sh
curl -fsSL https://kite-lang.pages.dev/install.sh | sh
```

Installs into `~/.local/bin`. Needs `curl` (or `wget`) and `tar`. On Debian/Ubuntu add `-s -- --deb`, on Fedora/RHEL `-s -- --rpm`.
Install clang with your package manager (`sudo apt install clang`).

## macOS (Apple silicon)

```sh
curl -fsSL https://kite-lang.pages.dev/install-macos.sh | sh
```

Install the command line tools first with `xcode-select --install`.

## Windows

```powershell
irm https://kite-lang.pages.dev/install.ps1 | iex
```

Installs into `%LOCALAPPDATA%\Kite\bin` and adds it to your user `PATH`. Install clang with `winget install LLVM.LLVM`.

> **Note:** Windows and macOS support is young. If something fails, open an issue with the full output of `kite build`.

## Check the installation

```sh
kite --version
kite init hello
cd hello
kite run
```

## Pin a version or uninstall

```sh
curl -fsSL https://kite-lang.pages.dev/install.sh | sh -s -- --version 1.1.0
curl -fsSL https://kite-lang.pages.dev/install.sh | sh -s -- --uninstall
```

## Next step

Follow [your first project](/guide/first-project/).
