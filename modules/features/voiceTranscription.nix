{ ... }: {
  flake.nixosModules.voiceTranscription =
    { pkgs, ... }:
    let
      # Keep transcription on the CPU so it works on every host, including
      # machines without a usable GPU or with a hybrid setup.
      whisper = pkgs.whisper-cpp.override {
        cudaSupport = false;
        rocmSupport = false;
        vulkanSupport = false;
        withSDL = true;
        withFFmpegSupport = false;
      };

      voiceTranscribe = pkgs.writeShellApplication {
        name = "voice-transcribe";

        runtimeInputs = with pkgs; [
          whisper
          curl
          coreutils
          gnused
        ];

        text = ''
          model_name="''${VOICE_MODEL:-small.en}"
          model_dir="''${XDG_DATA_HOME:-$HOME/.local/share}/whisper"
          output_dir="''${VOICE_TRANSCRIPT_DIR:-$HOME/Transcriptions}"
          model="$model_dir/ggml-$model_name.bin"
          url="https://huggingface.co/ggerganov/whisper.cpp/resolve/main/ggml-$model_name.bin"

          mkdir -p "$model_dir" "$output_dir"

          # Download the selected model once, then reuse it.
          if [ ! -s "$model" ]; then
            echo "Downloading Whisper model '$model_name'..."
            tmp="$model.tmp.$$"
            trap 'rm -f "$tmp"' EXIT

            curl -fL --retry 3 "$url" -o "$tmp"
            mv "$tmp" "$model"
            trap - EXIT
          fi

          if [ "$#" -gt 0 ]; then
            output="$1"
            append=true
          else
            output="$output_dir/$(date +%Y-%m-%d_%H-%M-%S).txt"
            append=false
          fi

          mkdir -p "$(dirname "$output")"

          # For an explicit path, preserve existing content and append.
          # Otherwise create a fresh timestamped transcript.
          if [ "$append" = true ]; then
            : >> "$output"
          else
            : > "$output"
          fi

          filter_pid=""
          stderr_filter_pid=""
          cleanup() {
            status=$?
            trap - EXIT INT TERM

            if [ -n "$filter_pid" ]; then
              exec 3>&- 2>/dev/null || true
              wait "$filter_pid" 2>/dev/null || true
            fi

            if [ -n "$stderr_filter_pid" ]; then
              exec 4>&- 2>/dev/null || true
              wait "$stderr_filter_pid" 2>/dev/null || true
            fi

            exit "$status"
          }
          trap cleanup EXIT INT TERM

          echo "Starting microphone transcription."
          echo "Model: $model_name"
          echo "Output: $output"
          echo "Press Ctrl+C to stop."
          echo

          # Filter whisper-stream's transcript piping it to the file and to the
          # console, so both show the same clean text. FD 3 is a pipe, not a
          # temporary file on disk.
          exec 3> >(exec 4>&-; sed -u \
            -e '/\[[[:space:]]*\(BLANK_AUDIO\|Inaudible\|Silence\)[[:space:]]*\]/Id' \
            -e '/^[[:space:]]*$/d' | tee -a "$output")
          filter_pid=$!

          # Hide whisper.cpp's progress/timing noise, but keep real errors.
          # VOICE_VERBOSE=1 restores the raw stderr stream.
          if [ "''${VOICE_VERBOSE:-0}" = "1" ]; then
            exec 4>&2
          else
            exec 4> >(exec 3>&-; sed -u \
              -e '/^whisper_/d' \
              -e '/^ggml_/d' >&2)
            stderr_filter_pid=$!
          fi

          # stdout is whisper-stream's own noisy real-time UI; the cleaned
          # transcript already reaches the console through `tee` above.
          whisper-stream \
            --model "$model" \
            --language en \
            --threads 2 \
            --no-gpu \
            --step 0 \
            --length 10000 \
            --vad-thold 0.6 \
            --file /dev/fd/3 \
            >/dev/null 2>&4

          exec 3>&-
          wait "$filter_pid"
          filter_pid=""

          exec 4>&-
          if [ -n "$stderr_filter_pid" ]; then
            wait "$stderr_filter_pid" 2>/dev/null || true
            stderr_filter_pid=""
          fi
        '';
      };
    in
    {
      environment.systemPackages = [ voiceTranscribe ];
    };
}
