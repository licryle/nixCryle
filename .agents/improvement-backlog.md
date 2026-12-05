# Improvement backlog

Agreed 2026-12-06. Status as of the last session; update as steps land.

## Done

1. ~~Kill the `specialArgs` repetition~~ — `modules/nix/lib.nix` defines `flake.lib.mkNixos`; all six hosts use it. (Committed 3ebafda.)

## In progress

3. Fix the `noctalia-save-settings` alias (`modules/1-core/coreConfig.nix`). Findings so far: `nix run .#noctalia` references an app that does not exist in this flake, and the `noctalia` binary has no `ipc` subcommand (it has `msg`). Decide the correct invocation, then make the output path cwd-independent.

## Pending

4. Update the README (stale: references `niriDesktop.nix`, wrong hosts/features listing, missing `--impure` and hook setup notes).
2. Freeze `system.stateVersion` per host instead of the shared `nixOsVersion` variable.
5. Split `china.nix` into composable aspects (mirror / clash-verge / fcitx5).
6. Fix the niri↔fcitx5 hidden dependency (interface option or factory param).
7. Rename or dissolve the numbered bundle dirs so names match contents.
8. Factory-ify gameCryle (nvidiaHybrid, VGN keymap, clearAmdGpioWake).
9. Extract the home-manager class (`flake.modules.homeManager.*`).
10. Decide on `initialPassword = "hell0Me"` in `sdCardHardware.nix` (sops/agenix or leave as throwaway).
11. Make `system.autoUpgrade` a deliberate per-host choice.
12. Hook hardening for untracked new files (optional; staged-file path works).
13. ~~Formatter check~~ — `flake.nix` sets `perSystem.formatter = pkgs.nixfmt`; the pre-commit hook runs `nix fmt -- --check`; the tree is nixfmt-clean. (Committed with this step.)
