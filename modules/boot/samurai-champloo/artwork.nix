{pkgs}: let
  python = pkgs.python3.withPackages (ps: [ps.pillow]);
  fonts = pkgs.nerd-fonts.jetbrains-mono;
  serif = pkgs.liberation_ttf;
in
  pkgs.runCommand "samurai-champloo-boot-artwork" {nativeBuildInputs = [python];} ''
    mkdir -p "$out"
    python ${./render.py} \
      ${../../../theme-assets/samurai-champloo/fuji-vermelho.png} \
      ${fonts}/share/fonts/truetype/NerdFonts/JetBrainsMono/JetBrainsMonoNerdFont-Regular.ttf \
      ${serif}/share/fonts/truetype \
      "$out"
  ''
