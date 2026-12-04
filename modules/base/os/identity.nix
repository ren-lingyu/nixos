{
  config,
  pkgs,
  lib,
  ...
}:
let
  identity = config.self.host.identity;
in
{
  config = lib.mkMerge [
    (lib.mkIf ((identity.keys.ssh.private.path or null) != null) {
      services.openssh.hostKeys = lib.mkDefault [
        {
          inherit (identity.keys.ssh) type;
          inherit (identity.keys.ssh.private) path;
        }
      ];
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
