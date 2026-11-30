{
  pkgs,
  lib,
  dms,
  ...
}: {
  imports = lib.optional (import ../../theme.nix == "samurai-champloo") ./samurai-greeter.nix;

  programs.dms-shell = {
    enable = true;
    # DMS 1.6.2 launches directly, without recording the initiating surface.
    # Forward its output to the Hyprland placement callback (including GPU/actions).
    package = dms.packages.${pkgs.stdenv.hostPlatform.system}.default.overrideAttrs (old: {
      postInstall =
        (old.postInstall or "")
        + ''
          chmod -R u+w "$out/share/quickshell/dms"
          patch --batch --fuzz=0 -p1 -d "$out/share/quickshell/dms" < ${./dms-launch-monitor.patch}
          substituteInPlace "$out/share/quickshell/dms/translations/poexports/pt.json" \
            --replace-fail '"up": "cima"' '"up": "Ligado há"'
        '';
    });
    # O Home Manager gerencia dms.service com o launcher desktop-shell.
    systemd.enable = false;
    enableSystemMonitoring = true;
    enableVPN = true;
    enableDynamicTheming = true;
    enableAudioWavelength = true;
    enableCalendarEvents = true;
    enableClipboardPaste = true;
  };
  programs.dms-greeter = {
    enable = true;
    compositor.name = "hyprland";
    configHome = "/home/z30n";
  };
}
