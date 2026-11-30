{
  lib,
  pkgs,
  ...
}: let
  theme = import ../theme.nix;
  coplandGrubTheme = import ./boot/copland/grub-theme.nix {inherit pkgs;};
in {
  imports =
    lib.optional (theme == "copland") ./boot/copland
    ++ lib.optional (theme == "samurai-champloo") ./boot/samurai-champloo;

  boot = {
    loader = {
      systemd-boot.enable =
        false;
      efi.canTouchEfiVariables =
        true;
      grub = {
        enable = true;

        efiSupport = true;

        device = "nodev";

        useOSProber =
          true;

        configurationLimit =
          10;

        theme = lib.mkIf (theme == "copland") coplandGrubTheme;
        splashImage = lib.mkIf (theme == "copland") "${coplandGrubTheme}/background.png";
      };
      timeout =
        5;
    };
  };
}
