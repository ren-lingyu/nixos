{ lib, hosts }:
let
  wireguardHosts_ = {
    aliyun = {
      number = 3;
      wireguard = {
        publicKey = "key-aliyun";
        listenPort = 51820;
        endpoint = {
          address = "203.0.113.3";
          port = 51820;
        };
      };
    };
    backup = {
      number = 5;
      wireguard = {
        publicKey = "key-backup";
        listenPort = 51821;
        endpoint = {
          address = "2001:db8::5";
          port = 51821;
        };
      };
    };
    thinkbook = {
      number = 2;
      wireguard = {
        publicKey = "key-thinkbook";
        listenPort = null;
        endpoint = null;
      };
    };
    matebook = {
      number = 4;
      wireguard = {
        publicKey = "key-matebook";
        listenPort = null;
        endpoint = null;
      };
    };
    excluded = {
      number = 9;
      wireguard = null;
    };
  };

  sshRegistry_ =
    lib.mapAttrs
      (
        name_: host_:
        host_
        // {
          publicIpAddress =
            ({
              aliyun = "203.0.113.3";
              backup = "2001:db8::5";
              public-only = "203.0.113.10";
            }).${name_} or null;
          identity.keys.ssh.public.key =
            if name_ == "excluded" then null else "ssh-ed25519 ${name_}-host-key";
        }
      )
      (
        wireguardHosts_
        // {
          public-only = {
            number = 10;
            wireguard = null;
          };
        }
      );

  mkNetworks_ =
    registry: enabledHostName:
    hosts.mkWireGuardNetworks {
      inherit registry;
      hostName = enabledHostName;
      privateKeyFile = "/run/wireguard-key";
      wgIpRule = hub: node: "10.100.${builtins.toString hub}.${builtins.toString node}";
      wgSubnetRule = hub: "10.100.${builtins.toString hub}.0/24";
      wgNameRule = number: "wg${builtins.toString number}";
    };

  singleHubRegistry_ = builtins.removeAttrs wireguardHosts_ [ "backup" ];
  noHubRegistry_ = builtins.removeAttrs wireguardHosts_ [
    "aliyun"
    "backup"
  ];

  topology_ = hosts.mkWireGuardTopology { registry = wireguardHosts_; };
  singleHubTopology_ = hosts.mkWireGuardTopology { registry = singleHubRegistry_; };
in
{
  inherit
    wireguardHosts_
    sshRegistry_
    mkNetworks_
    singleHubRegistry_
    noHubRegistry_
    topology_
    singleHubTopology_
    ;
}
