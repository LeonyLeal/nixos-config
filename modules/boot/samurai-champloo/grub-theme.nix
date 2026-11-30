{
  pkgs,
  artwork ? import ./artwork.nix {inherit pkgs;},
}: let
  font = pkgs.nerd-fonts.jetbrains-mono;
in
  pkgs.runCommand "samurai-champloo-grub-theme" {nativeBuildInputs = [pkgs.grub2];} ''
    mkdir -p "$out"
    cp ${./theme.txt} "$out/theme.txt"
    cp ${artwork}/grub.png "$out/background.png"
    cp ${artwork}/select_c.png "$out/select_c.png"
    for style in Regular Bold; do
      grub-mkfont -s 18 -r 0x20-0xff -o "$out/$style.pf2" \
        "${font}/share/fonts/truetype/NerdFonts/JetBrainsMono/JetBrainsMonoNerdFont-$style.ttf"
    done
  ''
