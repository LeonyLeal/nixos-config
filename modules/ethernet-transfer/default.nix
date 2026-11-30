{
  config,
  lib,
  pkgs,
  ...
}: let
  user = "z30n";
  share = "transferencia";
  interface = "eno1";
  routerSubnet = "192.168.3.0/24";
  directSubnet = "192.168.77.0/24";
  directAddress = "192.168.77.1/24";
  directProfile = "transferencia-direta";
  directUuid = "594eaa7e-43f9-4d81-910b-5a1e59ce549a";
  originalUuid = "741b6451-d8f6-3b2f-b493-f5d965dfb323";
  script = pkgs.writeScript "ethernet-transfer" ''
    #!${pkgs.bash}/bin/bash
    readonly interface=${lib.escapeShellArg interface}
    readonly share=${lib.escapeShellArg share}
    readonly direct_address=${lib.escapeShellArg directAddress}
    readonly direct_profile=${lib.escapeShellArg directProfile}
    readonly direct_uuid=${lib.escapeShellArg directUuid}
    readonly original_uuid=${lib.escapeShellArg originalUuid}
    ${builtins.readFile ./scripts.sh}
  '';
in {
  services.samba = {
    enable = true;
    openFirewall = false;
    nmbd.enable = false;
    winbindd.enable = false;

    settings = {
      global = {
        workgroup = "WORKGROUP";
        security = "user";
        "server min protocol" = "SMB2_10";
        "server max protocol" = "SMB3";
        "server signing" = "mandatory";
        "map to guest" = "Never";
        "disable netbios" = true;
        "smb ports" = "445";
        "hosts allow" = ["127.0.0.1" routerSubnet directSubnet];
      };

      ${share} = {
        path = "${config.users.users.${user}.home}/Games";
        browseable = true;
        "read only" = true;
        "guest ok" = false;
        "valid users" = user;
        "follow symlinks" = false;
      };
    };
  };

  # A eno1 também tem IPv6 público. Aceite apenas IPv4 das duas redes locais.
  networking.firewall.extraCommands = lib.concatMapStrings (subnet: ''
    iptables -A nixos-fw -i ${interface} -s ${subnet} -p tcp --dport 445 -j nixos-fw-accept
  '') [routerSubnet directSubnet];

  networking.networkmanager.ensureProfiles.profiles.${directProfile} = {
    connection = {
      id = directProfile;
      uuid = directUuid;
      type = "ethernet";
      interface-name = interface;
      autoconnect = false;
    };
    ipv4 = {
      method = "manual";
      address1 = directAddress;
      never-default = true;
      may-fail = false;
    };
    ipv6.method = "disabled";
  };

  home-manager.users.${user}.home.file =
    {
      "ethernet-transfer/README.md".source = ./README.md;
    }
    // lib.genAttrs (map (name: "ethernet-transfer/${name}.sh") [
      "status"
      "start-direct"
      "restore-network"
      "cleanup"
    ]) (_: {source = script;});
}
