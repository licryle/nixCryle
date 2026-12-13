# nixCryle

A modular **NixOS** configuration built with `flake-parts`, designed for flexible deployment across multiple Linux machines: bare-metal, WSL, VMs, and Apple Intel hardware.

## 📋 Overview

- **Systems**: x86_64-linux, aarch64-linux (Linux-only for now)
- **Hosts**: six machines (see below), each a short import list of named modules
- **Desktop**: Wayland (niri compositor) with the Noctalia shell and greeter
- **Containers**: Podman with Docker compatibility
- **Development**: VSCode, Git, direnv, Android tooling, local inference

## 🏗️ Project Structure

```
nixCryle/
├── flake.nix              # Inputs + flake-parts wiring (trivial on purpose)
├── flake.lock
├── opencode.json           # Registers .agents/skills for OpenCode
├── .agents/                # Agent skills + improvement backlog
├── .githooks/pre-commit    # Runs `nix flake check --impure` + `nix fmt --check` before committing
└── modules/
    ├── 0-hardware/         # appleIntelHardware, impureHardware, metalHardware,
    │                       # nvidiaSuspend, sdCardHardware, wslHardware
    ├── 1-core/             # bootSplash, coreConfig, nix, podman
    ├── 2-TUI/              # tuiSystem (base system bundle: coreConfig +
    │                       # devTools + voiceTranscription + user + home-manager)
    ├── 3-GUI/              # desktopConfig, niri, niriNoctaliaDesktop
    ├── features/           # canonMG3600, china, devTools, gaming,
    │                       # localInference, voiceTranscription, vmwareGuest
    ├── hosts/              # airCryle, gameCryle, nixCryle, proCryle,
    │                       # tourCryle, winCryle
    ├── nix/                # lib.nix — `self.lib.mkNixos` helper
    └── users/              # licryle.nix + user assets (wallpaper, themes)
```

Modules register themselves by name (`flake.nixosModules.<name>`); hosts reference them by name, so files can be moved freely. `self.lib.mkNixos` (modules/nix/lib.nix) builds each `nixosSystem` with the shared `specialArgs` in one place.

The numbered directories (`0-hardware/` … `3-GUI/`) are an intentional reading aid showing the layering — hardware, core, base, GUI — **not a dependency graph**. They exist so a human browsing the tree can figure out what to import; hosts import the modules they need explicitly, and nothing enforces the numbering.

## ⚠️ Impure evaluation

`modules/0-hardware/impureHardware.nix` imports `/etc/nixos/hardware-configuration.nix` from the host machine, so **every evaluation needs `--impure`** — including the pre-commit hook. Pure evaluation and CI are not possible by design.

## 🪝 Pre-commit hook

The repo ships a hook that evaluates the flake before each commit. Enable it once per clone:

```bash
git config core.hooksPath .githooks
```

It runs `nix flake check --impure --no-write-lock-file`, then `nix fmt -- --check` over tracked `.nix` files. Note: nix's `git+file` evaluation only sees tracked (or staged) files — `git add` new files before committing them.

## 🚀 Host Targets & Installation

All bare-metal hosts use `--impure` (impure hardware config):

```bash
sudo nixos-rebuild switch --flake .#<host> --impure
```

#### tourCryle — Portable Linux System (USB / SD Card)
```bash
# Set LUKS passphrase and build
read -s -l -P "Enter LUKS Passphrase: " PASS
echo "$PASS" > /tmp/luks-password.txt
nix build .#tourCryle
sudo ./result --build-memory 2048 --pre-format-files /tmp/luks-password.txt /tmp/luks-password.txt
rm /tmp/luks-password.txt
```
Then burn the image with balenaEtcher and boot from it (non-Apple-silicon machines).

#### winCryle — Windows Subsystem for Linux (WSL)
First download the most recent NixOS WSL image from [NixOS-WSL releases](https://github.com/nix-community/NixOS-WSL/releases), then in PowerShell:
```Powershell
wsl --install --from-file nixos.wsl
```
Then in WSL: `sudo nixos-rebuild switch --flake .#winCryle`

#### proCryle — Apple Mac Pro 2013
```bash
sudo nixos-rebuild switch --flake .#proCryle --impure
```

#### airCryle — Apple MacBook Air 2012
```bash
sudo nixos-rebuild switch --flake .#airCryle --impure
```

#### nixCryle — Generic NixOS System
```bash
sudo nixos-rebuild switch --flake .#nixCryle --impure
```

#### gameCryle — NVIDIA hybrid gaming host
```bash
sudo nixos-rebuild switch --flake .#gameCryle --impure
```

## ⚙️ Configuration Modules

### Hardware (`modules/0-hardware/`)

- **impureHardware**: imports the host's `/etc/nixos/hardware-configuration.nix`
- **metalHardware**: bare-metal/VM base — boot, NetworkManager, printing, sleep policy
- **wslHardware**: WSL integration via the `nixos-wsl` input
- **sdCardHardware**: SD/USB boot with LUKS + disko partitioning
- **appleIntelHardware**: Broadcom WiFi (`wl`) for Apple Intel machines
- **nvidiaSuspend**: wires NVIDIA sleep services into suspend-then-hibernate

### Core (`modules/1-core/`)

- **coreConfig**: locale, timezone, fish aliases, auto-upgrade from `github:licryle/nixCryle`
- **nix**: GC (weekly), store optimisation, experimental features
- **podman**: containers with Docker compatibility
- **bootSplash**: Plymouth boot theme (from `licryle/nixos-modules`)

### Desktop (`modules/3-GUI/`)

- **desktopConfig**: PipeWire, portals, XDG, base desktop apps
- **niri**: niri compositor wrapper (keybindings, startup)
- **niriNoctaliaDesktop**: full desktop stack — imports tuiSystem (the base profile) + desktopConfig + china + niri + Noctalia greeter

### Features (`modules/features/`)

- **devTools**: VSCode, Git, gh, lazygit, direnv, Android Studio, opencode
- **gaming**: Steam, controller bridging (ds4 → Xbox), game tools
- **china**: SJTU mirror, clash-verge proxy, fcitx5 pinyin IME
- **voiceTranscription**: CPU-only whisper.cpp transcription script
- **localInference**: LM Studio, Strata (terminal-app, with `strata-serve-qwen` / `strata-stop` helpers)
- **canonMG3600**: CUPS printing + SANE scanning for the Canon MG3600

### Users (`modules/users/`)

- **licryle.nix**: home-manager config for user `licryle` (kitty, wallpaper, Noctalia theme)

## 🔐 Security Notes

- **LUKS encryption** for USB/SD card installations
- **SSH hardening**: ServerAliveInterval, TCPKeepAlive
- **Sudo visibility**: password shown as asterisks (`pwfeedback`)
- **NetworkManager** for network management

## 📝 License

This project is provided as-is. Review and modify configurations to suit your needs.

## 🔗 External Resources

- [NixOS Documentation](https://nixos.org/manual/nixos/)
- [Home Manager](https://github.com/nix-community/home-manager)
- [Flake Parts](https://flake.parts/)
- [Disko](https://github.com/nix-community/disko)
