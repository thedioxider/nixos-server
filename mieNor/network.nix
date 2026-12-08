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
      after = [ "network-online.target" ];
      before = [ "user@${toString config.users.users.servant.uid}.service" ];
    in
    {
      description = "Route IRC connections through direct interface";
      wantedBy = [ "multi-user.target" ];
      wants = after;
      after = after;
      before = before;
      requiredBy = before;

      path = [ pkgs.iproute2 ];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
      };

      script = ''
        ensure_rule() {
          local output
          if ! output=$(LC_ALL=C ip rule add "$@" 2>&1); then
            if [[ "$output" != "RTNETLINK answers: File exists" ]]; then
              echo "$output" >&2
              return 1
            fi
          fi
        }

        for port in 6667 6697; do
          ensure_rule pref 370 ipproto tcp dport "$port" lookup main
          ensure_rule pref 390 ipproto tcp dport "$port" unreachable
        done
      '';
    };
}
