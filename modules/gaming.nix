{
  pkgs,
  pkgsUnstable,
  ...
}: {
  users.users.z30n.extraGroups = ["gamemode"];

  # G923 Xbox/PC usa HID++ do kernel, não o new-lg4ff da versão PlayStation.
  boot.kernelModules = ["hid-logitech-hidpp" "joydev"];

  # Instala as permissões para ajustar o volante no Oversteer sem sudo.
  services.udev.packages = [pkgs.oversteer];

  # Alguns firmwares iniciam em modo Xbox (c26d); o modo PC usa c26e.
  services.udev.extraRules = ''
    ACTION=="add", SUBSYSTEM=="usb", ENV{DEVTYPE}=="usb_device", ATTR{idVendor}=="046d", ATTR{idProduct}=="c26d", RUN+="${pkgs.usb-modeswitch}/bin/usb_modeswitch -v 046d -p c26d -m 01 -r 01 -C 0x03 -M 0f00010142"
  '';

  programs = {
    steam.enable =
      true;
    gamescope = {
      enable = true;

      # A Steam bloqueia a elevação de capabilities ao iniciar jogos.
      capSysNice = false;
    };
    gamemode = {
      enable = true;

      # Mais conservador para nosso NixOS atual.
      enableRenice = false;
    };
  };

  environment.systemPackages = with pkgs; [
    oversteer
    usb-modeswitch

    # Epic / GOG / Amazon.
    (heroic.override {
      extraPkgs = pkgs':
        with pkgs'; [
          gamescope
          gamemode
        ];
    })

    # 2.15.1+ corrige a instalação do GE-Proton 11 travada em 99%.
    pkgsUnstable.protonup-qt
  ];

  hardware.graphics = {
    extraPackages = [pkgs.gamescope-wsi];
    extraPackages32 = [pkgs.pkgsi686Linux.gamescope-wsi];
  };
}
