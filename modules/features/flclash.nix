{ inputs, ... }: {
  flake.nixosModules.flclash =
    {
      config,
      pkgs,
      lib,
      ...
    }:

    let
      owner = config.users.users.licryle;
      ownerUid = toString owner.uid;
      ownerGid = toString config.users.groups.${owner.group}.gid;
      version = "0.9.7";

      caBundle = pkgs.fetchurl {
        url = "https://curl.se/ca/cacert-2026-09-25.pem";
        hash = "sha256-pBtdNWrql6Up/ifg9zFtL52UbXWSdHbPnPG5BjfQBQU=";
      };

      # Main FlClash repository.
      flclash-src = pkgs.fetchgit {
        url = "https://github.com/concord-net/FlClash.git";
        rev = "v${version}";
        fetchSubmodules = false;
        hash = "sha256-vE8R/LPDuOKPq0R4pDBwnrjvdHmKzoEzYWIhDsLDhoI=";
      };

      # prism_ui submodule.
      prism-ui-src = pkgs.fetchgit {
        url = "https://github.com/chen08209/prism_ui.git";
        rev = "c661c8040033daac613f12e8bedae0f4d061e69f";
        fetchSubmodules = false;
        hash = "sha256-dvpdiqXhYDUPKDuiI1fx0iNHRT2L8Dt7ChT47ZH2caI=";
      };

      # concord submodule.
      concord-src = pkgs.fetchgit {
        url = "https://github.com/concord-net/concord.git";
        rev = "75f4014f32e149732979cf167485820199263400";
        fetchSubmodules = false;
        hash = "sha256-RY5w8leKkmIhxEqYBu5mwG/s1Qr8wcnFMa1Hg8n4GnU=";
      };

      # Assemble the repositories without SSH submodule fetching.
      src = pkgs.runCommand "flclash-${version}-source" { } ''
        mkdir -p "$out"
        cp -a ${flclash-src}/. "$out/"
        chmod -R u+w "$out"

        rm -rf "$out/plugins/prism_ui"
        mkdir -p "$out/plugins/prism_ui"
        cp -a ${prism-ui-src}/. "$out/plugins/prism_ui/"

        rm -rf "$out/concord"
        mkdir -p "$out/concord"
        cp -a ${concord-src}/. "$out/concord/"
      '';

      # Offline crates.io vendor trees for the three Rust builds:
      #   - plugins/native (cargo invoked by the flutter_rust_bridge hook)
      #   - services/helper (cargo invoked by the setup hook)
      #   - concord (cargo workspace built by xtask dist)
      fetchCargoVendor =
        name: lockfile: hash:
        pkgs.rustPlatform.fetchCargoVendor {
          inherit name hash;
          src = pkgs.runCommand "${name}-lockfile" { } ''
            mkdir -p "$out"
            cp ${lockfile} "$out/Cargo.lock"
          '';
        };

      nativeCargoDeps =
        fetchCargoVendor "flclash-native-cargo-deps" "${flclash-src}/plugins/native/rust/Cargo.lock"
          "sha256-o8w2X0z8HxCSCJJ1HGY3xwsfBECnSw5wxB1dGuFNO9Y=";
      helperCargoDeps =
        fetchCargoVendor "flclash-helper-cargo-deps" "${flclash-src}/services/helper/Cargo.lock"
          "sha256-UVSdSOK8+Yfttp7OK1IXB8XuMyx3+HdhOXBdlz6nffs=";
      concordCargoDeps =
        fetchCargoVendor "flclash-concord-cargo-deps" "${concord-src}/Cargo.lock"
          "sha256-J2/ztJPTvzQKrHLPYlsBaJAZpudN9QtrM59YMkD8Ot8=";

      # Offline Go module proxy for the Tailscale library built by concord's
      # crates/tsnet build script.
      tsnetGoDeps = pkgs.fetchGoModules {
        name = "flclash-tsnet-go-modules";
        hash = "sha256-Cxk2tL5w8wgQqCCyhy5kWuO2R3P2SEAmh7zlefGlTQ0=";
        inherit src;
        modRoot = "concord/crates/tsnet/go";
        proxyVendor = true;
        env.GOTOOLCHAIN = "local";
      };

      # native_toolchain_rust drives rustup show active-toolchain and
      # rustup run <channel> cargo ...; provide a shim backed by nixpkgs' rust.
      rustupShim = pkgs.writeShellScriptBin "rustup" ''
        case "''${1:-}" in
          show)
            echo "1.100.1-x86_64-unknown-linux-gnu (default)"
            ;;
          run)
            # rustup run <toolchain> <command> [args...]
            shift 2
            shift
            exec ${pkgs.cargo}/bin/cargo "$@"
            ;;
          *)
            echo "rustup shim: unsupported invocation: $*" >&2
            exit 1
            ;;
        esac
      '';

      flclash = pkgs.flutter350.buildFlutterApplication {
        pname = "flclash";
        inherit version src;

        # Keep the project's lockfile.
        autoPubspecLock = src + "/pubspec.lock";
        gitHashes = { };
        dontUseCmakeConfigure = true;

        customSourceBuilders = {
          sqlite3 =
            { version, src, ... }:
            let
              sqlcipher = pkgs.stdenv.mkDerivation {
                name = "libsqlcipher.so";

                src = pkgs.fetchurl {
                  url = "https://github.com/simolus3/sqlite3.dart/releases/download/sqlite3-${version}/libsqlcipher.x64.linux.so";
                  hash = "sha256-Y4n6W5ehWN5BhsfK/u4SslZDbpKfCpM+dL1tucEAzAw=";
                };

                unpackPhase = ":";
                installPhase = ''
                  mkdir -p $out/lib
                  cp $src $out/lib/libsqlcipher.so
                '';
              };
            in
            pkgs.stdenv.mkDerivation (finalAttrs: {
              pname = "sqlite3";
              inherit version src;
              inherit (src) passthru;

              setupHook = pkgs.writeScript "${finalAttrs.pname}-setup-hook" ''
                sqliteFixupHook() {
                  runtimeDependencies+=('${pkgs.lib.getLib pkgs.sqlite}')
                  runtimeDependencies+=('${pkgs.lib.getLib sqlcipher}')
                }

                preFixupHooks+=(sqliteFixupHook)
              '';

              postPatch =
                if pkgs.lib.versionAtLeast version "3.5.0" then
                  ''
                    substituteInPlace lib/src/hook/compile/description.dart \
                      --replace-fail "return fromGitHub(LibraryType.sqlite3);" "return LookupSystem('sqlite3');"
                    substituteInPlace lib/src/hook/compile/description.dart \
                      --replace-fail "return fromGitHub(LibraryType.sqlcipher);" "return LookupSystem('sqlcipher');"
                  ''
                else
                  pkgs.lib.optionalString (pkgs.lib.versionAtLeast version "3.2.0") ''
                    substituteInPlace lib/src/hook/description.dart \
                      --replace-fail "return PrecompiledFromGithubAssets(LibraryType.sqlite3);" "return LookupSystem('sqlite3');"
                  '';

              installPhase = ''
                runHook preInstall
                cp --recursive . "$out"
                runHook postInstall
              '';
            });
        };

        flutterBuildFlags = [
          "--dart-define=APP_ENV=stable"
        ];

        nativeBuildInputs = with pkgs; [
          imagemagick
          pkg-config
          cmake
          ninja
          go_1_27
          rustc
          cargo
          rustupShim
          makeWrapper
          # desktopItems alone install nothing: the .desktop install hook only
          # runs when copyDesktopItems is in nativeBuildInputs.
          copyDesktopItems
          # NOTE: deliberately NOT adding llvmPackages.libclang here. In this
          # nixpkgs, make-derivation's makeDependencyOutputs maps every build
          # input through getDev, so libclang contributes clang's dev output.
          # That dev output's nix-support/propagated-build-inputs propagates the
          # *unwrapped* clang (bin/clang++), which stdenv then prepends to PATH.
          # The Flutter wrapper only *appends* its proper clang-wrapper to PATH,
          # so CMake (flutter_tools sets CXX=clang++) picks the unwrapped clang++
          # and fails to link (missing glibc crt objects: Scrt1.o/crti.o/...).
          # bindgen only needs libclang.so, which LIBCLANG_PATH below provides.
        ];

        buildInputs = with pkgs; [
          python3
          gtk3
          libsecret
          keybinder3
          libayatana-appindicator
          sqlcipher
        ];

        env = {
          LIBCLANG_PATH = "${pkgs.llvmPackages.libclang.lib}/lib";
          CARGO_NET_OFFLINE = "true";
        };

        # Configure sqlite3 to use Nix-provided SQLCipher rather than
        # downloading its own precompiled binary. The upstream pubspec.yaml
        # already defines a hooks.user_defines block, so merge the sqlite3
        # entry into it instead of appending a duplicate hooks: key (which
        # would make the YAML invalid and break flutter config).
        postPatch = ''
          sed -i '/^  user_defines:$/a \
            sqlite3:\
              source: system\
              name: sqlcipher' pubspec.yaml

          # Upstream has an invalid final modifier on a named parameter, which
          # Dart rejects with "Can't have modifier 'final' here".
          substituteInPlace lib/views/profiles/custom/rules.dart \
            --replace-fail 'final VoidCallback? onPressed,' 'VoidCallback? onPressed,'

          # Cargo discovers config from the working directory and its ancestors.
          # The hooks run cargo from plugins/native, services/helper and concord,
          # so put the offline vendor config in each of those directories.
          mkdir -p plugins/native/.cargo services/helper/.cargo
          substitute ${nativeCargoDeps}/.cargo/config.toml \
            plugins/native/.cargo/config.toml \
            --subst-var-by vendor ${nativeCargoDeps}
          substitute ${helperCargoDeps}/.cargo/config.toml \
            services/helper/.cargo/config.toml \
            --subst-var-by vendor ${helperCargoDeps}
          substitute ${concordCargoDeps}/.cargo/config.toml \
            concord/.cargo/config.vendor.toml \
            --subst-var-by vendor ${concordCargoDeps}
          cat concord/.cargo/config.vendor.toml >> concord/.cargo/config.toml
          rm concord/.cargo/config.vendor.toml

          # concord's tsnet build script requires the exact Go toolchain named
          # in go.mod; point it at the Go release provided by nixpkgs.
          substituteInPlace concord/crates/tsnet/go/go.mod \
            --replace-fail 'toolchain go1.27.3' 'toolchain go1.27.5'
        '';

        preBuild = ''
          # nixpkgs' path-dependency package config points at the read-only
          # source store path. Point the plugins at the writable build tree so
          # their patched files, cargo configs and build caches are used.
          chmod u+w .dart_tool/package_config.json
          substituteInPlace .dart_tool/package_config.json \
            --replace-fail "file://${src}" "file://$PWD"

          # Dart's hooks runner only forwards a whitelist of environment
          # variables to hooks (NIX_*, CARGO_*, PATH, ...). PKG_CONFIG_PATH is
          # not in it, so Cargo build scripts that poke at GTK libraries via
          # pkg-config run with no search path. Expose a pkg-config wrapper on
          # PATH that restores the Nix-computed search path before delegating
          # to the real nixpkgs wrapper.
          mkdir -p .pkg-config-shim
          # Built with echo, not a heredoc: nixfmt re-indents indented
          # strings, which would break a <<EOF terminator and the
          # shebang line.
          {
            echo "#!${pkgs.runtimeShell}"
            echo "export PKG_CONFIG_PATH=\"$PKG_CONFIG_PATH\""
            echo "exec ${pkgs.pkg-config}/bin/pkg-config \"\$@\""
          } > .pkg-config-shim/pkg-config
          chmod +x .pkg-config-shim/pkg-config
          export PATH="$PWD/.pkg-config-shim:$PATH"

          # Give Go a persistent offline configuration. The Dart hook runner
          # drops GOPROXY/GOMODCACHE/GOSUMDB from the environment, but concord's
          # tsnet build script reads them via go env -json and forwards the
          # result to its go build.
          mkdir -p "$HOME/.config/go"
          GOENV="$HOME/.config/go/env" GOTOOLCHAIN=local go env -w \
            GOPATH="$HOME/go" \
            GOMODCACHE="$HOME/go/pkg/mod" \
            GOCACHE="$HOME/.cache/go-build" \
            GOPROXY="file://${tsnetGoDeps}" \
            GOSUMDB=off

          install -Dm644 ${caBundle} concord/assets/ca-certificates.crt
        '';

        postInstall = ''
          # The nixpkgs install phase symlinks every top-level bundle file into
          # $out/bin, and dartFixupHook then tries to wrap everything in there.
          # manifest.json is a regular data file, so wrapping it fails. The app
          # reads it from beside its executable in $out/app/flclash anyway.
          rm -f "$out/bin/manifest.json"

          install -Dm644 assets/images/icon.png \
            "$out/share/icons/hicolor/256x256/apps/flclash.png"

          wrapProgram "$out/bin/FlClash" \
            --prefix LD_LIBRARY_PATH : "${lib.makeLibraryPath [ pkgs.sqlcipher ]}"
        '';

        postFixup = ''
          ${pkgs.python3}/bin/python3 - "$out/app/flclash" <<'PY'
          import hashlib
          import json
          import pathlib
          import sys

          app = pathlib.Path(sys.argv[1])
          core = app / "FlClashCore"
          helper = app / "FlClashHelperService"
          manifest_path = app / "manifest.json"

          # Calculate the hash after Nix ELF fixup.
          core_hash = hashlib.sha256(core.read_bytes()).hexdigest()

          # Read the previous hash embedded in the manifest.
          manifest = json.loads(manifest_path.read_text())
          old_hash = manifest["coreSha256"]

          old_bytes = old_hash.encode()
          new_bytes = core_hash.encode()

          # Synchronize the helper's embedded Core hash.
          helper_data = helper.read_bytes()
          occurrences = helper_data.count(old_bytes)

          if occurrences == 0:
              raise RuntimeError(
                  f"Old Core hash {old_hash} not found in FlClashHelperService"
              )

          helper_data = helper_data.replace(old_bytes, new_bytes)
          helper.write_bytes(helper_data)

          # Synchronize the manifest.
          manifest["coreSha256"] = core_hash
          manifest_path.write_text(json.dumps(manifest, separators=(",", ":")) + "\n")

          # Verify all three artifacts.
          assert hashlib.sha256(core.read_bytes()).hexdigest() == core_hash
          assert json.loads(manifest_path.read_text())["coreSha256"] == core_hash
          assert new_bytes in helper.read_bytes()
          assert old_bytes not in helper.read_bytes()

          print(f"FlClash Core SHA-256: {core_hash}")
          print(f"Updated helper hash ({occurrences} occurrence(s))")
          print("Manifest and helper synchronized successfully")
          PY
        '';

        desktopItems = [
          (pkgs.makeDesktopItem {
            # The desktop-file ID must match the GTK application ID
            # (linux/CMakeLists.txt: APPLICATION_ID "com.follow.clash"), so the
            # entry is installed as com.follow.clash.desktop.
            name = "com.follow.clash";
            desktopName = "FlClash";
            exec = "FlClash %U";
            icon = "flclash";
            comment = "A multi-platform proxy client";
            categories = [ "Network" ];
          })
        ];

        meta = {
          description = "A multi-platform proxy client";
          homepage = "https://github.com/concord-net/FlClash";
          license = lib.licenses.gpl3Plus;
          platforms = lib.platforms.linux;
          mainProgram = "FlClash";
        };
      };

    in
    {
      environment.systemPackages = [ flclash ];

      networking.nftables.enable = true;
      networking.firewall = {
        checkReversePath = "loose";
        trustedInterfaces = [ "FlClash" ];
        extraReversePathFilterRules = ''iifname { "FlClash" } accept comment "trusted interface"'';
      };

      boot.kernel.sysctl."net.ipv4.ip_forward" = 1;

      systemd.services.flclash-helper = {
        description = "FlClash privileged helper";
        wantedBy = [ "multi-user.target" ];
        wants = [ "network-online.target" ];
        after = [
          "network-online.target"
          "nftables.service"
          "iptables.service"
        ];

        environment = {
          FLCLASH_HELPER_OWNER_UID = ownerUid;
          FLCLASH_HELPER_OWNER_GID = ownerGid;
        };

        serviceConfig = {
          Type = "simple";
          User = "root";
          Group = owner.group;

          ExecStart = "${flclash}/app/flclash/FlClashHelperService";

          RuntimeDirectory = "flclash";
          RuntimeDirectoryMode = "0755";

          Restart = "on-failure";
          RestartSec = 5;
        };
      };
    };
}
