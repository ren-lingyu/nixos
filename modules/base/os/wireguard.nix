{ config, lib, ... }:
let
  interfaceNames_ = config.self.wireguard.managedInterfaces;
in
{
  options = {
    self.wireguard = {
      firewall = {
        restrictOutput = lib.mkOption {
          type = lib.types.bool;
          internal = true;
          readOnly = true;
          description = "Whether to restrict locally initiated traffic on managed WireGuard interfaces.";
        };

        extraOutputAllowRules = lib.mkOption {
          type = lib.types.lines;
          internal = true;
          default = "";
          description = "Additional nftables allow rules for managed WireGuard output.";
        };
      };

      managedInterfaces = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        internal = true;
        readOnly = true;
        description = "WireGuard interfaces generated for this host from the host registry.";
      };
    };
  };

  config = {
    networking = lib.mkIf (config.self.wireguard.firewall.restrictOutput && interfaceNames_ != [ ]) {
      nftables.tables.wireguard-egress = {
        family = "inet";
        content = ''
          chain output {
            type filter hook output priority filter; policy accept;

            oifname { ${
              lib.concatMapStringsSep ", " (name: ''"${name}"'') interfaceNames_
            } } jump restricted-output
          }

          chain restricted-output {
            ct direction reply ct state established accept
            ct direction reply ct state related meta l4proto { icmp, ipv6-icmp } accept

            ${config.self.wireguard.firewall.extraOutputAllowRules}

            reject
          }
        '';
      };
    };
  };
}
