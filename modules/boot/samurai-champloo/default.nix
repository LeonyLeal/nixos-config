{
  config,
  lib,
  pkgs,
  ...
}: let
  artwork = import ./artwork.nix {inherit pkgs;};
  grubTheme = import ./grub-theme.nix {inherit artwork pkgs;};
  plymouthTheme = import ./plymouth-theme.nix {inherit artwork pkgs;};
in {
  boot = {
    loader.grub = {
      theme = grubTheme;
      splashImage = "${grubTheme}/background.png";
      backgroundColor = "#ecddc4";
      gfxmodeEfi = "1920x1080,1366x768,1280x720,1024x768,auto";
      extraInstallCommands =
        lib.concatMapStringsSep "\n" (mirror: ''
          ${lib.getExe pkgs.python3} ${./localize-grub.py} \
            ${lib.escapeShellArg "${mirror.path}/grub/grub.cfg"} \
            ${lib.getExe' pkgs.grub2 "grub-script-check"} \
            ${lib.escapeShellArg config.system.nixos.distroName}
        '')
        config.boot.loader.grub.mirroredBoots;
    };
    plymouth = {
      enable = true;
      theme = "samurai-champloo";
      themePackages = [plymouthTheme];
    };
    consoleLogLevel = 3;
    kernelParams = [
      "quiet"
      "udev.log_level=3"
      "rd.systemd.show_status=false"
      "systemd.show_status=false"
    ];
    initrd = {
      verbose = false;
      kernelModules = lib.optionals config.hardware.nvidia.enabled ["nvidia" "nvidia_modeset" "nvidia_drm"];
    };
  };

  # Keep the font config and its font directory usable across the initrd handoff.
  boot.initrd.systemd.services.plymouth-start.environment.FONTCONFIG_FILE =
    lib.mkIf config.boot.initrd.systemd.enable "/etc/fonts/fonts.conf";
  boot.initrd.preLVMCommands = lib.mkIf (!config.boot.initrd.systemd.enable) (lib.mkBefore ''
    export FONTCONFIG_FILE=/etc/fonts/fonts.conf
  '');
  environment.etc."plymouth/fonts".source = "${pkgs.dejavu_fonts.minimal}/share/fonts/truetype";
  fonts.packages = [pkgs.dejavu_fonts.minimal];
  services.journald.storage = "persistent";
}
