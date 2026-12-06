# Improvement backlog

Agreed 2026-12-06. Status as of the last session; update as steps land.

## Done

1. ~~Kill the `specialArgs` repetition~~ — `modules/nix/lib.nix` defines `flake.lib.mkNixos`; all six hosts use it. (Committed 3ebafda.)

## In progress

3. ~~Fix the `noctalia-save-settings` alias~~ — dropped. The command never worked (`.#noctalia` app doesn't exist, no `ipc` subcommand) and nothing consumed its output; the declarative source of truth is `modules/users/licryle/noctalia-v5.toml`. (Committed with this step.)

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
