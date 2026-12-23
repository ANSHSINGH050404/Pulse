# Pulse

Pulse is an MIT-licensed Linux system monitor written in Blood. It shows live CPU history, RAM, swap, and network throughput alongside a sortable process list. GPU utilization appears on systems that expose it through the Linux DRM `gpu_busy_percent` counter.

## Installation

Requires x86-64 Linux with glibc 2.34 or newer.

### Quick install

```sh
curl -fsSL https://raw.githubusercontent.com/ANSHSINGH050404/Pulse/main/install.sh | sh
```

Installs Pulse to `~/.local/bin/pulse` after verifying the release SHA-256. Set `PULSE_INSTALL_DIR` to install elsewhere.

### Homebrew

```sh
brew tap ANSHSINGH050404/pulse
brew trust ANSHSINGH050404/pulse
brew install pulse
```

### Nix

Run Pulse directly:

```sh
nix run github:ANSHSINGH050404/Pulse
```

Or install it into your profile:

```sh
nix profile install github:ANSHSINGH050404/Pulse
```

The flake packages the published release binary and patches it for NixOS.

## Build and run

From this directory, with Blood 0.0.19 and Clang available on your PATH:

```sh
blood build --release -o pulse
./pulse
```

Pulse uses an interactive UTF-8 terminal. Give it at least 47 columns and 17 rows to see the full layout.

| Key | Action |
| --- | --- |
| `c`, `m`, `p` | Sort processes by CPU, resident memory, or PID |
| `↑` / `↓` or `k` / `j` | Scroll processes |
| `a` | Toggle animation |
| `q` or `Ctrl-C` | Quit |

Use `./pulse --no-motion` to start with animations off. The process list is read-only.

## Sampling and animation

Pulse samples system metrics every 250 ms and the process list roughly once a second. An independent render loop runs about 60 times per second. It scrolls the CPU chart between samples and eases the meter bars at eighth-cell resolution. The printed readings show the latest samples. Pulse sends only changed rows and uses synchronized updates on terminals that support them.

Run `blood check` and `blood test` from this directory. Blood handles sampling, calculations, and rendering. A small C file handles Linux terminal setup, input, and monotonic timing.

## CI and releases

GitHub Actions checks and tests Pulse, builds the release binary, and verifies the Nix flake on pushes and pull requests. Pushing a `v*` tag (matching the version in `package.blood`) packages a deterministic release archive and uploads it to GitHub Releases. When cutting a release, update the version in `package.blood`, `install.sh`, and `flake.nix`, plus the release archive SHA-256 in `flake.nix`.

See [LICENSE](LICENSE) for the MIT terms.
