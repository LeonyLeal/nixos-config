{
  pkgs,
  artwork ? import ./artwork.nix {inherit pkgs;},
}:
pkgs.runCommand "samurai-champloo-plymouth-theme" {} ''
  theme="$out/share/plymouth/themes/samurai-champloo"
  mkdir -p "$theme"
  cp ${artwork}/plymouth.png "$theme/background.png"
  cp ${./samurai-champloo.script} "$theme/samurai-champloo.script"
  cp ${artwork}/line.png ${artwork}/track.png "$theme/"
  cat > "$theme/samurai-champloo.plymouth" <<EOF
  [Plymouth Theme]
  Name=Samurai Champloo
  Description=Fuji Vermelho
  ModuleName=script

  [script]
  ImageDir=$theme
  ScriptFile=$theme/samurai-champloo.script
  EOF
''
