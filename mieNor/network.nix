{
  config,
  lib,
  pkgs,
  ...
}:
{
  imports = [ ./vpn.nix ];

  boot.extraModulePackages = with config.boot.kernelPackages; [ amneziawg ];

  services = {
    # zerotierone = {
    #   enable = true;
    #   joinNetworks = [ "d5e5fb65370f636a" ];
    # };
    resolved.enable = true;
    v2raya = {
      enable = true;
      cliPackage = pkgs.xray;
    };
  };

  networking.networkmanager.enable = true;

  networking.firewall = {
    enable = false;
  };

  systemd.services.weechat-egress =
    let
      after = [
        "network-online.target"
        "mihomo.service"
        "awg-dmnt.service"
      ];
    in
    {
      description = "Route IRC connections through direct interface";
      wantedBy = [ "multi-user.target" ];
      partOf = after;
      requires = after;
      after = after;

      path = [ pkgs.iproute2 ];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
      };

      script = ''
        for port in 6667 6697; do
          ip rule delete ipproto tcp dport "$port" unreachable protocol 37 || true
          ip rule add ipproto tcp dport "$port" unreachable protocol 37
          ip rule delete ipproto tcp dport "$port" lookup main protocol 37 || true
          ip rule add ipproto tcp dport "$port" lookup main protocol 37
        done
      '';

      preStop = ''
        for port in 6667 6697; do
          ip rule delete ipproto tcp dport "$port" unreachable protocol 37 || true
          ip rule delete ipproto tcp dport "$port" lookup main protocol 37 || true
        done
      '';
    };
}
