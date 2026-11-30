{pkgs, ...}: let
  artcraftVersion = "0.19.2";
  artcraftSrc = pkgs.fetchurl {
    url = "https://github.com/storytold/craft-launcher/releases/download/v${artcraftVersion}/artcraft-launcher-${artcraftVersion}-linux-x86_64.AppImage";
    hash = "sha256-AhgImRbWC00oiCXRVC8Tyyyl+2kUGPQQIgH0OoTRvns=";
  };
  artcraftContents = pkgs.appimageTools.extract {
    pname = "artcraft-launcher";
    version = artcraftVersion;
    src = artcraftSrc;
  };
  artcraftLauncher = pkgs.appimageTools.wrapType2 {
    pname = "artcraft-launcher";
    version = artcraftVersion;
    src = artcraftSrc;
    extraInstallCommands = ''
      mkdir -p $out/share
      cp -r ${artcraftContents}/usr/share/applications $out/share/
      cp -r ${artcraftContents}/usr/share/icons $out/share/
    '';
    meta = {
      description = "Instala, atualiza e abre os aplicativos da suíte ArtCraft";
      homepage = "https://github.com/storytold/craft-launcher";
      license = with pkgs.lib.licenses; [mit asl20];
      platforms = ["x86_64-linux"];
      mainProgram = "artcraft-launcher";
    };
  };
in {
  # Seleciona o GNOME Keyring explicitamente no Hyprland.
  home.file.".vscode/argv.json".text = builtins.toJSON {
    "password-store" = "gnome-libsecret";
  };

  home.packages = with pkgs; [
    artcraftLauncher
    spotify
    obsidian
    file-roller
    syncthing
    vlc
    discord
    stremio-linux-shell
    qbittorrent
    qutebrowser
    cmatrix
    pavucontrol
    loupe
    papers
    gnome-disk-utility
    qalculate-gtk
    remmina
  ];
}
