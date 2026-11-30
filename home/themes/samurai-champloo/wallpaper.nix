{
  lib,
  osConfig,
  pkgs,
  ...
}: let
  assets = ../../../theme-assets/samurai-champloo;
  fallback = assets + "/wallpaper-2519103905-still.jpg";
  video = assets + "/wallpaper-2519103905.mp4";
  launcher = pkgs.writeShellScript "samurai-champloo-wallpaper" ''
    exec ${lib.getExe pkgs.mpvpaper} --layer bottom \
      -o 'no-config no-audio terminal=no loop-file=inf speed=0.8 cache=no demuxer-max-bytes=64MiB demuxer-max-back-bytes=16MiB hwdec=auto-safe' \
      ALL ${video}
  '';
  allowPlayback = pkgs.writeShellScript "samurai-champloo-wallpaper-allowed" ''
    exec ${pkgs.python3}/bin/python3 ${../copland/wallpaper-fullscreen.py} \
      --allow-playback ${lib.getExe' osConfig.programs.hyprland.package "hyprctl"}
  '';
in {
  home.packages = [pkgs.mpvpaper];

  systemd.user.services.samurai-champloo-wallpaper-still = {
    Unit = {
      Description = "Samurai Champloo static Workshop background";
      PartOf = ["graphical-session.target"];
      After = ["graphical-session.target"];
      Requisite = ["graphical-session.target"];
    };
    Service = {
      ExecStart = "${lib.getExe pkgs.swaybg} --mode fill --image ${fallback}";
      Restart = "on-failure";
      RestartSec = 3;
    };
    Install.WantedBy = ["graphical-session.target"];
  };

  systemd.user.services.samurai-champloo-wallpaper = {
    Unit = {
      Description = "Samurai Champloo animated wallpaper";
      PartOf = ["graphical-session.target"];
      After = ["graphical-session.target" "dms.service" "samurai-champloo-wallpaper-still.service"];
      Wants = ["samurai-champloo-wallpaper-still.service"];
      Requisite = ["graphical-session.target"];
      # Entrar e sair de tela cheia conta como paradas e partidas normais.
      StartLimitIntervalSec = 0;
    };
    Service = {
      ExecCondition = allowPlayback;
      ExecStart = launcher;
      # O handler de SIGTERM do mpvpaper 1.8 pode liberar o contexto libmpv
      # enquanto o render ainda está em curso. O leitor de vídeo é descartável.
      KillSignal = "SIGKILL";
      SuccessExitStatus = "SIGKILL";
      LimitCORE = 0;
      Restart = "on-failure";
      RestartSec = 15;
    };
    Install.WantedBy = ["graphical-session.target"];
  };
}
