{ inputs, ... }: {
  flake.nixosModules.localInference =
    { pkgs, ... }:
    let
      strata = inputs.nixos-modules.packages.${pkgs.stdenv.hostPlatform.system}.strata;

      # `strata launch --no-tui` serves, prints the address and returns, so the
      # runtime keeps running in the background. The browser is opened from the
      # host (not inside the FHS), where xdg-open reaches the desktop session.
      strata-serve-qwen = pkgs.writeShellApplication {
        name = "strata-serve-qwen";
        runtimeInputs = [
          pkgs.curl
          pkgs.xdg-utils
        ];
        text = ''
          ${strata}/bin/strata launch \
            --family qwen4-35b-a3b \
            --model Compact \
            --context 128k \
            --vision on \
            --ple q8 \
            --mtp off \
            --no-tui \
            "$@"

          # Nothing was served for these, so there is no page to open.
          for arg in "$@"; do
            case "$arg" in
              --plan|--stop|--status|--show-key|--list-presets|--delete-preset) exit 0 ;;
            esac
          done

          url=http://127.0.0.1:8080/
          for _ in $(seq 1 20); do
            if curl --silent --fail --max-time 1 --output /dev/null "$url"; then
              xdg-open "$url" >/dev/null 2>&1 &
              exit 0
            fi
            sleep 0.5
          done

          echo "strata is serving, but $url did not answer yet; open it manually." >&2
        '';
      };

      strata-stop = pkgs.writeShellApplication {
        name = "strata-stop";
        text = ''
          exec ${strata}/bin/strata launch --stop "$@"
        '';
      };
    in
    {
      environment.systemPackages = with pkgs; [
        lmstudio
        strata
        strata-serve-qwen
        strata-stop
      ];
    };
}
