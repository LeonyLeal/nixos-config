let
  make = {
    name,
    background,
    surface,
    surfaceVariant,
    raised,
    outline,
    text,
    muted,
    accent,
    accentText,
    light ? false,
  }: {
    inherit light;
    dms = {
      name = "Samurai Champloo · ${name}";
      primary = accent;
      primaryText = accentText;
      primaryContainer = surfaceVariant;
      secondary = muted;
      inherit background surface surfaceVariant outline;
      backgroundText = text;
      surfaceText = text;
      surfaceVariantText = muted;
      surfaceTint = accent;
      surfaceContainer = surface;
      surfaceContainerHigh = surfaceVariant;
      surfaceContainerHighest = raised;
      warning = "#D8A15C";
      error = "#D6755F";
      info = "#7FB4CA";
    };
    inherit text muted accent;
  };
in {
  selected = "azul-do-ceu";
  variants = {
    azul-do-ceu = make {
      name = "Azul do Céu";
      background = "#142A3D";
      surface = "#142838";
      surfaceVariant = "#1B3B54";
      raised = "#274C63";
      outline = "#4B5E6E";
      text = "#FDF8EF";
      muted = "#B8CECB";
      accent = "#E4937B";
      accentText = "#142838";
    };
    vermelho-do-fuji = make {
      name = "Vermelho do Fuji";
      background = "#302624";
      surface = "#3D2B27";
      surfaceVariant = "#49322D";
      raised = "#573C36";
      outline = "#78564E";
      text = "#FDF8EF";
      muted = "#DAC4AF";
      accent = "#E6957E";
      accentText = "#2B211F";
    };
    papel-da-gravura = make {
      name = "Papel da Gravura";
      background = "#F8F0DF";
      surface = "#FDF8EF";
      surfaceVariant = "#E6DBC1";
      raised = "#DAC9AA";
      outline = "#B6A78F";
      text = "#273947";
      muted = "#515248";
      accent = "#8D4232";
      accentText = "#FDF8EF";
      light = true;
    };
  };
}
