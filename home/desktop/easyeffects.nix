{
  config,
  lib,
  pkgs,
  pkgsUnstable,
  ...
}: let
  settingsFile = "${config.xdg.configHome}/easyeffects/db/easyeffectsrc";
  configureRouting = pkgs.writeShellScript "configure-headset-easyeffects" ''
    ${pkgs.coreutils}/bin/install -d ${lib.escapeShellArg "${config.xdg.configHome}/easyeffects/db"}
    write_setting() {
      ${pkgsUnstable.kdePackages.kconfig}/bin/kwriteconfig6 \
        --file ${lib.escapeShellArg settingsFile} --group "$1" --key "$2" "$3"
    }
    write_setting EffectsPipelines processAllInputs true
    write_setting EffectsPipelines processAllOutputs false
    write_setting StreamInputs useDefaultInputDevice true
    write_setting StreamInputs listenToMic false
    write_setting StreamInputs listenToMicIncludesOutputEffects false
    write_setting StreamOutputs useDefaultOutputDevice true
    write_setting StreamOutputs linkToVirtualSource false
  '';
  loadPreset = pkgs.writeScript "load-headset-easyeffects-preset" ''
    #!${pkgs.python3}/bin/python3
    import os
    import socket
    import subprocess
    import time

    address = os.path.join(os.environ["XDG_RUNTIME_DIR"], "EasyEffectsServer")
    deadline = time.monotonic() + 20
    submitted = False
    while time.monotonic() < deadline:
        try:
            with socket.socket(socket.AF_UNIX) as client:
                client.settimeout(1)
                client.connect(address)
                client.sendall(b"get_last_loaded_preset:input\n")
                response = b""
                while not response.endswith(b"\n"):
                    data = client.recv(4096)
                    if not data:
                        raise OSError("Control socket closed without a response")
                    response += data
            if submitted and response.strip() == b"Fuxi-H3":
                break
            if not submitted:
                subprocess.run(
                    ["${pkgsUnstable.easyeffects}/bin/easyeffects", "--load-preset", "Fuxi-H3"],
                    check=True, timeout=3,
                )
                submitted = True
        except (OSError, subprocess.SubprocessError):
            pass
        time.sleep(0.1)
    else:
        raise SystemExit("EasyEffects did not confirm the Fuxi-H3 preset")
  '';
in {
  services.easyeffects = {
    enable = true;
    # 8.2.9 includes fixes for DeepFilterNet interruptions under load.
    package = pkgsUnstable.easyeffects;
    preset = "Fuxi-H3";
    extraPresets.Fuxi-H3.input = {
      blocklist = [];
      plugins_order = ["echo_canceller#0" "deepfilternet#0" "limiter#0"];
      "echo_canceller#0" = {
        bypass = false;
        input-gain = 0.0;
        output-gain = 0.0;
        echo-canceller = {
          enable = true;
          mobile-mode = false;
          enforce-high-pass = true;
          automatic-gain-control = false;
        };
        noise-suppression = {
          enable = false;
          level = "Moderate";
        };
        high-pass = {
          enable = true;
          full-band = true;
        };
      };
      "deepfilternet#0" = {
        bypass = false;
        input-gain = 0.0;
        output-gain = 3.0;
        attenuation-limit = 40.0;
        min-processing-threshold = -10.0;
        max-erb-processing-threshold = 30.0;
        max-df-processing-threshold = 20.0;
        min-processing-buffer = 1;
        post-filter-beta = 0.0;
      };
      "limiter#0" = {
        bypass = false;
        input-gain = 0.0;
        output-gain = 0.0;
        threshold = -3.0;
        gain-boost = false;
        alr = false;
        oversampling = "None";
        sidechain-type = "Internal";
      };
    };
  };

  # Configure writable application settings, so the UI remains usable.
  systemd.user.services.easyeffects.Service = {
    ExecStartPre = configureRouting;
    ExecStartPost = loadPreset;
  };
}
