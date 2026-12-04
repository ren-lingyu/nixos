{
  config,
  pkgs,
  lib,
  llib,
  ...
}:
let
  identity = config.self.host.identity;
in
{
  options.self.host.identity = lib.mkOption {
    type = lib.types.submodule {
      options = {
        rootAccess = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Whether this host has direct access to the root identity.";
        };
        keys.ssh = lib.mkOption {
          type = lib.types.nullOr llib.types.identities.ssh;
          default = null;
          description = "SSH identity of this host.";
        };
      };
    };
    readOnly = true;
    description = "Static identity declaration for this Host.";
  };

  config = lib.mkMerge [
    (lib.mkIf ((identity.keys.ssh.private.path or null) != null) {
      services.openssh.hostKeys = lib.mkDefault (
        lib.filter (key: key.type != identity.keys.ssh.type) [
          {
            bits = 4096;
            path = "/etc/ssh/ssh_host_rsa_key";
            type = "rsa";
          }
          {
            path = "/etc/ssh/ssh_host_ed25519_key";
            type = "ed25519";
          }
        ]
        ++ [
          {
            inherit (identity.keys.ssh) type;
            inherit (identity.keys.ssh.private) path;
          }
        ]
      );
    })

    (lib.mkIf ((identity.keys.ssh.private.key or null) != null) {
      age.secrets.ssh-identity = {
        rekeyFile = identity.keys.ssh.private.key;
        intermediary = true;
      };
    })

    (lib.mkIf identity.rootAccess {
      environment.systemPackages = with pkgs; [ yubikey-manager ];

      services.pcscd = {
        enable = lib.mkDefault true;
      };
    })
  ];
}
