{
  inputs,
  pkgs,
  ...
}: let
  radminPackage = inputs.radmin-vpn-linux.packages.${pkgs.stdenv.hostPlatform.system}.default;

  # O NixOS gerencia as regras da interface radminvpn0.
  radmin-vpn-linux = radminPackage.overrideAttrs (old: {
    postInstall =
      (old.postInstall or "")
      + ''
        wrapProgram "$out/bin/radmin-vpn-linux" --add-flags --no-firewall
      '';
  });
in {
  networking.networkmanager = {
    enable = true;

    plugins = [
      pkgs.networkmanager-openconnect
    ];
  };

  networking.firewall = {
    allowedTCPPorts = [49160];
    allowedUDPPorts = [49160];

    interfaces.radminvpn0 = {
      allowedTCPPorts = [80 3000 8080];

      # Anúncios de mundos LAN do Minecraft Java recebidos pela VPN.
      allowedUDPPorts = [4445];
    };
  };

  programs.globalprotect-openconnect.enable =
    true;

  environment.systemPackages = with pkgs; [
    wireguard-tools

    wireguard-ui

    openconnect

    networkmanager-openconnect

    radmin-vpn-linux

    # Diagnostics

    tcpdump

    nmap

    mtr

    iperf3

    bind

    socat

    netcat-openbsd

    whois

    ethtool

    traceroute

    # Hardware

    pciutils

    usbutils

    # Existing tools

    thc-hydra

    unixtools.arp
  ];
}
