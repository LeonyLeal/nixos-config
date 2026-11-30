{
  inputs,
  lib,
  pkgs,
  ...
}: let
  upstream = inputs.dank-greeter;
  assets = ../../theme-assets/samurai-champloo;
  palettes = import (assets + "/palettes.nix");
  palette = palettes.variants.${palettes.selected};
  artwork = assets + "/shono-${palettes.selected}.png";
  shell = pkgs.runCommand "samurai-champloo-dank-greeter" {nativeBuildInputs = [pkgs.patch];} ''
    mkdir -p "$out"
    cp -r ${upstream}/quickshell/. "$out/"
    rm -f "$out/DankCommon"
    cp -r ${upstream.inputs.dank-qml-common}/DankCommon "$out/"
    chmod -R u+w "$out"
    patch --batch --fuzz=0 -p1 -d "$out" < ${./samurai-greeter.patch}
  '';
  greeter = upstream.lib.mkDmsGreeter pkgs;
in {
  fonts.packages = [pkgs.liberation_ttf];
  system.build.samuraiGreeterShell = shell;

  programs.dms-greeter.package = pkgs.symlinkJoin {
    name = "samurai-champloo-greeter";
    paths = [greeter];
    nativeBuildInputs = [pkgs.makeWrapper];
    postBuild = ''
      wrapProgram "$out/bin/dms-greeter" \
        --set DMS_GREETER_SHELL_DIR ${shell} \
        --set SAMURAI_GREETER_WALLPAPER ${artwork} \
        --set SAMURAI_GREETER_PALETTE ${lib.escapeShellArg (builtins.toJSON palette.dms)}
    '';
  };
}
