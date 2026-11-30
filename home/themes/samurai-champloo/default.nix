{
  config,
  lib,
  osConfig,
  pkgs,
  ...
}: let
  assets = ../../../theme-assets/samurai-champloo;
  palettes = import (assets + "/palettes.nix");
  palette = palettes.variants.${palettes.selected};
  gallery = lib.mapAttrs' (name: value:
    lib.nameValuePair "DankMaterialShell/themes/samurai-champloo-${name}.json" {
      text = builtins.toJSON value.dms;
    })
  palettes.variants;
  themePath = "${config.xdg.configHome}/DankMaterialShell/themes/samurai-champloo-${palettes.selected}.json";
  shono = assets + "/shono-${palettes.selected}.png";
  quickshell = lib.getExe osConfig.programs.dms-shell.quickshell.package;
  transition = pkgs.runCommand "samurai-champloo-transition" {} ''
    mkdir -p "$out/login" "$out/logout"
    for mode in login logout; do
      cp ${./transition.qml} "$out/$mode/shell.qml"
      ln -s ${assets}/mishima-*.png "$out/$mode/"
    done
  '';
  loginAnimation = pkgs.writeShellScript "samurai-champloo-login" ''
    runtime="''${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
    if ! mkdir "$runtime/samurai-champloo-login-''${HYPRLAND_INSTANCE_SIGNATURE:-unknown}" 2>/dev/null; then
      exit 0
    fi
    exec ${quickshell} --no-duplicate --path ${transition}/login
  '';
  logoutAnimation = pkgs.writeShellScriptBin "samurai-champloo-logout" ''
    export SAMURAI_TRANSITION_MODE=logout
    exec ${pkgs.bash}/bin/bash ${./logout.sh} \
      ${quickshell} ${transition}/logout ${lib.getExe' pkgs.coreutils "timeout"}
  '';
  fullscreen = pkgs.writeShellScript "samurai-champloo-wallpaper-fullscreen" ''
    exec ${pkgs.python3}/bin/python3 ${../copland/wallpaper-fullscreen.py} \
      ${lib.getExe' osConfig.programs.hyprland.package "hyprctl"} \
      ${lib.getExe' pkgs.systemd "systemctl"} samurai-champloo-wallpaper.service
  '';
  rgb = color: lib.toLower (lib.removePrefix "#" color);
in {
  imports = [./wallpaper.nix];

  desktop.dms = {
    logoutCommand = lib.getExe logoutAnimation;
    preset = {
      settings = {
        currentThemeName = "custom";
        currentThemeCategory = "custom";
        customThemeFile = themePath;
        matugenSmartMode = false;
        matugenTemplateGtk = false;
        matugenTemplateKitty = false;
        customPowerActionLogout = lib.getExe logoutAnimation;
        lockScreenWallpaperPath = "${shono}";
        lockScreenWallpaperFillMode = "Fill";
        lockScreenShowProfileImage = true;
        screenPreferences.wallpaper = [];
      };
      bar = {};
      defaultBar = {
        id = "default";
        name = "Barra principal";
        enabled = true;
        position = 0;
        screenPreferences = ["all"];
        leftWidgets = ["launcherButton" "workspaceSwitcher"];
        centerWidgets = ["music" "clock" "weather"];
        rightWidgets = ["systemTray" "cpuUsage" "memUsage" "notificationButton" "controlCenterButton"];
      };
      session = {
        isLightMode = palette.light;
        wallpaperPath = "${shono}";
        perMonitorWallpaper = false;
        perModeWallpaper = false;
        wallpaperCyclingEnabled = false;
      };
    };
  };

  xdg.configFile =
    gallery
    // {
      "hypr/hyprland.lua".text = lib.mkAfter ''
        hl.config({
          misc = {
            background_color = "rgb(2b211f)",
          },
          general = {
            col = {
              active_border = { colors = { "rgba(${rgb palette.accent}ff)" }, angle = 0 },
              inactive_border = "rgba(${rgb palette.dms.outline}aa)",
            },
          },
        })
        hl.on("hyprland.start", function()
          hl.exec_cmd("${loginAnimation}")
          hl.exec_cmd("${fullscreen}")
        end)
        hl.on("window.fullscreen", function()
          hl.exec_cmd("${fullscreen}")
        end)
        hl.on("window.destroy", function()
          hl.exec_cmd("${fullscreen}")
        end)
      '';
    };

  programs.kitty.settings = {
    background = palette.dms.background;
    foreground = palette.text;
    selection_background = palette.dms.surfaceVariant;
    selection_foreground = palette.text;
    cursor = palette.accent;
    url_color = palette.accent;
    active_border_color = palette.accent;
    inactive_border_color = palette.dms.outline;
  };
  dconf.settings."org/gnome/desktop/interface".color-scheme =
    if palette.light
    then "prefer-light"
    else "prefer-dark";
}
