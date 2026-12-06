# Improvement backlog

Agreed 2026-12-06. Re-analysed at HEAD 76113f3 (staged backlog edit included).
Purged (user not interested): stateVersion freeze, sdCard initialPassword, per-host autoUpgrade, hook hardening, china.nix split.
Accepted by design: `modules/0-hardware/impureHardware.nix` requires `--impure` for every evaluation; pure `nix flake check` and pure CI are out of scope. Revisit only if CI becomes a goal.

## Verified at this re-analysis

- `nix flake check --impure --no-write-lock-file` → pass on x86_64-linux.
- `nix flake check --impure --all-systems --no-build` → pass (x86_64-linux + aarch64-linux packages).
- `nix fmt -- --check $(git ls-files '*.nix')` → pass.
- Pure `nix flake check` → fails on `impureHardware`; expected.

## Pending

### 6. Decouple niri from its external commands

`modules/3-GUI/niri.nix` assumes more than the compositor: fcitx5 toggle (provided by `china`), Noctalia launcher/OSD/lock (provided by `niriNoctaliaDesktop`), kitty terminal (provided by `userLicryle`), polkit-gnome agent (provided by `desktopConfig`), `vmware-user` (provided by `desktopConfig`), and Apple `smc::kbd_backlight`. On gameCryle the Apple backlight device is wrong; on non-Noctalia/non-fcitx5 compositions the binds are dead.

Acceptance: niri takes these as options/factory parameters (terminal, IME toggle command, keyboard-backlight device, start-noctalia/start-vmware flags) or derives them from config; no hardcoded `fcitx5-remote` or `smc::kbd_backlight`. `vmwareGuest` must wire the `vmware-user` session spawn through the new mechanism (deferred from item 14).

Files: `modules/3-GUI/niri.nix`, `modules/3-GUI/niriNoctaliaDesktop.nix`, `modules/features/china.nix`, `modules/users/licryle.nix`.

### 7. Rename or dissolve numbered bundle dirs

`0-hardware`, `1-core`, `2-TUI`, `3-GUI` imply an order the module system does not use. `tuiSystem` is now the base bundle, not TUI; `features` is unnumbered.

Acceptance: directory names describe content (`hardware/`, `core/`, `profiles/`, `desktop/`, ...), module attr names match (`baseSystem`/`desktopProfile`/...), and README/comments follow.

### 8. Factory-ify gameCryle

`modules/hosts/gameCryle.nix` still contains the NVIDIA hybrid/offload setup, AMD GPIO wake package + service, VGN98Pro keymap data, USB quirks, and host-specific kernel params. `canonMG3600` and `gaming` are also gameCryle-specific in practice (hardcoded USB serial; NVIDIA env in Steam).

Acceptance: gameCryle host file is a short inventory; `nvidiaHybrid`, `amdGpioWake`, `vgn98pro`, `canonMG3600`, and the gaming-NVIDIA env are named/factory modules or `_hosts/gameCryle/` modules; no device serial or NVIDIA assumption leaks into generic `features/`.

### 9. Extract the home-manager class

NixOS modules currently set `home-manager.*` (`coreConfig`, `desktopConfig`, `gaming`) and rely on `tuiSystem` importing the HM NixOS module. This crosses module classes and creates hidden dependencies.

Acceptance: HM-only config lives under `flake.modules.homeManager.*` (or `flake.homeModules.*`), `home-manager.users.${user}.imports` pulls them in, and no NixOS module sets `home-manager.users` directly.

### 10. Make `mkNixos` inject hostPlatform and hostName

`modules/nix/lib.nix` centralises `specialArgs` but still leaves `nixpkgs.hostPlatform` unset for `tourCryle` and `winCryle`; every host also repeats an inline `{ networking.hostName = ...; }` module.

Acceptance: `mkNixos` sets `nixpkgs.hostPlatform = system` and accepts `hostName`; host files drop the inline hostName module; `nix eval .#nixosConfigurations.tourCryle.config.nixpkgs.hostPlatform.system` → `"x86_64-linux"` (same for winCryle).

### 11. Move foundation config out of `flake.nix`

`flake.nix` still owns constants, `systems`, `_module.args`, and `perSystem.formatter`, and destructures unused `self`/`withSystem`.

Acceptance: `flake.nix` is only `mkFlake { inherit inputs; } (import-tree ./modules)`; a foundation module owns constants/systems/formatter; no unused lambda args.

### 12. Make the desktop profile self-contained

`niriNoctaliaDesktop` does not import `tuiSystem` (or a base profile), yet relies on it for `coreConfig`, Nix, Podman, bootSplash, the user, and home-manager. Hosts must import both; `devTools` is imported twice.

Acceptance: importing `niriNoctaliaDesktop` alone is a complete desktop; it imports the base profile; hosts import one profile; `devTools` appears once. Move winCryle's remaining binfmt/nix-ld settings into `wslHardware` or a WSL profile at the same time.

### 13. Extract inline packages to `perSystem.packages`

Inline derivations: `voiceTranscribe`, `ds4XboxBridge`, `scantpaper`, `nvidiaOffload`, `amdOffload`, `clearAmdGpioWake`, `git-investigate`.

Acceptance: `nix build .#voice-transcribe`, `.#ds4-xbox-bridge`, `.#scantpaper`, `.#git-investigate` work; modules consume `self.packages.${system}.<name>`; build definitions no longer live inside NixOS modules.

Progress: `git-investigate` done — lives in `../nixos-modules` (`modules/git-investigate.nix`, commit 259afca, pushed); nixCryle lock bumped to that rev and `devTools.nix` consumes `inputs.nixos-modules.packages.${system}.git-investigate`. Remaining inline derivations (voiceTranscribe, ds4XboxBridge, scantpaper, nvidiaOffload, amdOffload, clearAmdGpioWake) still pending.

### ~~14. Remove VMware guest leftovers~~ — done

VMware guest support moved to the opt-in `vmwareGuest` feature module (no current host imports it); the unconditional `vmware-user` startup spawn was removed from niri. The session spawn is NOT yet restored for guests — deferred to item 6 by user decision (niri spawns become options there; `vmwareGuest` must set the vmware-user one).

### ~~15. Dead-argument and redundancy cleanup~~ — done

Removed all dead lambda patterns (deadnix exits 0), the empty `packages = [ ]`, and the duplicate `allowUnfree` in appleIntelHardware (nix.nix sets it globally). The redundant `hardware.graphics.enable` in proCryle/tourCryle was kept (user decision). Not wired into the hook.

### 16. Refresh stale comments and README details

`metalHardware` says it extends `coreConfig` but does not; `wslHardware` says “Full desktop/GUI config”; `tuiSystem` says “WSL stack: coreConfig only”; `niriNoctaliaDesktop` says `desktopConfig → systemConfig → coreConfig`; README calls `niriNoctaliaDesktop` a full stack without mentioning the base profile.

Acceptance: comments match the real imports; README documents the base→desktop dependency and the current module names.

### 17. Consolidate remaining inputs / aarch64 policy

Root nixpkgs is now followed by disko, nixos-modules, wechat-devtools, noctalia, wrapper-modules. Remaining duplicates: `nixos-modules` flake-parts (`17c9…`), `wechat-devtools.fenix.nixpkgs` (`02c0…`), and `wechat-devtools.nixpkgsBuild` (`50ab…`). `aarch64-linux` is in `systems` but skipped by the default `nix flake check` (passes with `--all-systems`).

Acceptance: add `nixos-modules.inputs.flake-parts.follows = "flake-parts"` and `wechat-devtools.inputs.fenix.inputs.nixpkgs.follows = "nixpkgs"`; decide whether `nixpkgsBuild` should follow; either keep aarch64 and document `--all-systems`, or drop it.

### 18. Split `metalHardware` by concern

`metalHardware` mixes boot loader/networking/printing/Bluetooth with logind sleep policy, systemd sleep settings, LUKS swap unlock, and resume device.

Acceptance: separate boot/network, sleep-policy, and luks-swap modules; hosts compose them; no behavior change.
