{
  lib,
  monitors,
  identities,
}:
lib.types.submodule {
  options = {
    name = lib.mkOption {
      type = lib.types.nonEmptyStr;
      description = "Name of this Host resource.";
    };

    number = lib.mkOption {
      type = lib.types.ints.positive;
      description = "Stable number assigned to this Host.";
    };

    users = lib.mkOption {
      type = lib.types.attrsOf lib.types.ints.unsigned;
      default = { };
      apply =
        value:
        let
          uids = lib.attrValues value;
        in
        assert lib.assertMsg (
          lib.length uids == lib.length (lib.unique uids)
        ) "UIDs in a Host user registry must be unique.";
        value;
      description = "Host user registry mapping Host-local user names to unique numeric UIDs.";
    };

    monitors = lib.mkOption {
      type = monitors;
      default = { };
      apply =
        value:
        let
          values = lib.attrValues value;
          names = map (monitor: monitor.name) values;
        in
        assert lib.assertMsg (
          lib.count (monitor: monitor.role == "default") values <= 1
        ) "At most one monitor may have role = default.";
        assert lib.assertMsg (
          lib.length names == lib.length (lib.unique names)
        ) "Monitor names must be unique.";
        assert lib.assertMsg (builtins.all (
          monitor: monitor.role != "default" || monitor.mode != null
        ) values) "Default monitors must provide a mode.";
        value;
      description = "Static monitor declarations for this Host.";
    };

    identity = lib.mkOption {
      type = lib.types.submodule {
        options = {
          rootAccess = lib.mkOption {
            type = lib.types.bool;
            default = false;
            description = "Whether this host has direct access to the root identity.";
          };
          keys.ssh = lib.mkOption {
            type = lib.types.nullOr identities.ssh;
            default = null;
            description = "SSH identity of this host.";
          };
        };
      };
      default = { };
      description = "Static identity declaration for this Host.";
    };

    publicIpAddress = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      description = "Public IP address assigned to this Host.";
    };

    wireguard = lib.mkOption {
      type = lib.types.nullOr (
        lib.types.submodule {
          options = {
            publicKey = lib.mkOption {
              type = lib.types.nonEmptyStr;
              description = "WireGuard public key for this Host.";
            };
            privateKey = lib.mkOption {
              type = lib.types.either (lib.types.addCheck lib.types.path builtins.isPath) lib.types.nonEmptyStr;
              description = builtins.concatStringsSep "\n" [
                "WireGuard private key material for this Host."
                "Path values point to a repository file; string values contain the key material inline."
                "Stored private key material should be encrypted."
              ];
            };
            listenPort = lib.mkOption {
              type = lib.types.nullOr lib.types.port;
              default = null;
              description = "Local UDP port on which WireGuard listens.";
            };
            endpoint = lib.mkOption {
              type = lib.types.nullOr (
                lib.types.submodule {
                  options = {
                    address = lib.mkOption {
                      type = lib.types.nonEmptyStr;
                      description = "Reachable address of this WireGuard endpoint.";
                    };
                    port = lib.mkOption {
                      type = lib.types.port;
                      description = "Reachable UDP port of this WireGuard endpoint.";
                    };
                  };
                }
              );
              default = null;
              description = "WireGuard endpoint reachable by other Hosts.";
            };
          };
        }
      );
      default = null;
      apply =
        value:
        assert lib.assertMsg (
          value == null || value.endpoint == null || value.listenPort != null
        ) "A Host with a WireGuard endpoint must provide wireguard.listenPort.";
        value;
      description = "Static WireGuard configuration for this Host.";
    };
  };
}
