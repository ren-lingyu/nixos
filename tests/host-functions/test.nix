{
  lib,
  runCommand,
  hostNetworkFixture,
  hosts,
}:
let
  inherit (hostNetworkFixture)
    mkNetworks_
    wireguardHosts_
    singleHubRegistry_
    noHubRegistry_
    topology_
    singleHubTopology_
    sshRegistry_
    ;
  noHubTopology_ = hosts.mkWireGuardTopology (
    hosts.mkWireGuardNetworkData { registry = noHubRegistry_; }
  );

  singleHub_ = mkNetworks_ singleHubRegistry_ "thinkbook";
  thinkbook_ = mkNetworks_ wireguardHosts_ "thinkbook";
  aliyun_ = mkNetworks_ wireguardHosts_ "aliyun";
  backup_ = mkNetworks_ wireguardHosts_ "backup";
  matebook_ = mkNetworks_ wireguardHosts_ "matebook";
  noHub_ = mkNetworks_ noHubRegistry_ "thinkbook";

  sshTargets_ = hosts.mkSshTargets {
    registry = sshRegistry_;
    topology = topology_;
  };

  publicSshTargets_ = hosts.mkSshTargets {
    registry = sshRegistry_;
    topology = { };
  };

  missingPublicKeySshTargets_ = hosts.mkSshTargets {
    registry = sshRegistry_ // {
      public-only = sshRegistry_.public-only // {
        identity.keys.ssh.public.key = null;
      };
    };
    topology = { };
  };

  missingKeySshTargets_ = hosts.mkSshTargets {
    registry = sshRegistry_ // {
      matebook = sshRegistry_.matebook // {
        identity.keys.ssh.public.key = null;
      };
    };
    topology = topology_;
  };

  missingIdentitySshTargets_ = hosts.mkSshTargets {
    registry = sshRegistry_ // {
      matebook = sshRegistry_.matebook // {
        identity.keys.ssh = null;
      };
    };
    topology = topology_;
  };

  isolationRules_ = config: config.nftables.tables."wireguard-isolation".content;

  peersByKey_ =
    peers:
    builtins.listToAttrs (
      builtins.map (peer: {
        name = peer.publicKey;
        value = peer;
      }) peers
    );

  expectedHubPeers_ = {
    "key-backup" = {
      publicKey = "key-backup";
      allowedIPs = [ "10.100.3.5/32" ];
      endpoint = null;
      persistentKeepalive = null;
    };
    "key-thinkbook" = {
      publicKey = "key-thinkbook";
      allowedIPs = [ "10.100.3.2/32" ];
      endpoint = null;
      persistentKeepalive = null;
    };
    "key-matebook" = {
      publicKey = "key-matebook";
      allowedIPs = [ "10.100.3.4/32" ];
      endpoint = null;
      persistentKeepalive = null;
    };
  };

  wireguardAssertion_ =
    wireguard: nftablesEnabled:
    (hosts.mkHostNetworkModule {
      registry = { };
      networks = { };
      topology = { };
    } { inherit wireguard; } { config.networking.nftables.enable = nftablesEnabled; }).assertions;
  wireguardAssertionMessage_ = "WireGuard routing isolation requires networking.nftables.enable.";

  checks_ = [
    (
      wireguardAssertion_ wireguardHosts_.thinkbook.wireguard false == [
        {
          assertion = false;
          message = wireguardAssertionMessage_;
        }
      ]
    )
    (
      wireguardAssertion_ wireguardHosts_.thinkbook.wireguard true == [
        {
          assertion = true;
          message = wireguardAssertionMessage_;
        }
      ]
    )
    (
      wireguardAssertion_ null false == [
        {
          assertion = true;
          message = wireguardAssertionMessage_;
        }
      ]
    )
    (mkNetworks_ wireguardHosts_ "excluded" == { })

    (
      topology_ == {
        aliyun = {
          name = "wg3";
          subnet = "10.100.3.0/24";
          nodes = {
            aliyun = "10.100.3.3";
            backup = "10.100.3.5";
            matebook = "10.100.3.4";
            thinkbook = "10.100.3.2";
          };
        };
        backup = {
          name = "wg5";
          subnet = "10.100.5.0/24";
          nodes = {
            aliyun = "10.100.5.3";
            backup = "10.100.5.5";
            matebook = "10.100.5.4";
            thinkbook = "10.100.5.2";
          };
        };
      }
    )
    (builtins.attrNames singleHubTopology_ == [ "aliyun" ])
    (builtins.attrNames singleHub_.wireguard.interfaces == [ "wg3" ])
    (noHubTopology_ == { })
    (noHub_.nftables.tables == { })
    (
      builtins.attrNames thinkbook_.wireguard.interfaces == [
        "wg3"
        "wg5"
      ]
    )
    (
      builtins.attrNames aliyun_.wireguard.interfaces == [
        "wg3"
        "wg5"
      ]
    )

    (thinkbook_.wireguard.interfaces.wg3.ips == [ "10.100.3.2/24" ])
    (thinkbook_.wireguard.interfaces.wg3.listenPort == null)
    (
      thinkbook_.wireguard.interfaces.wg3.peers == [
        {
          publicKey = "key-aliyun";
          allowedIPs = [ "10.100.3.0/24" ];
          endpoint = "203.0.113.3:51820";
          persistentKeepalive = 25;
        }
      ]
    )
    (
      thinkbook_.wireguard.interfaces.wg5.peers == [
        {
          publicKey = "key-backup";
          allowedIPs = [ "10.100.5.0/24" ];
          endpoint = "[2001:db8::5]:51821";
          persistentKeepalive = 25;
        }
      ]
    )
    (!thinkbook_.wireguard.interfaces.wg3.allowedIPsAsRoutes)
    (!thinkbook_.wireguard.interfaces.wg5.allowedIPsAsRoutes)
    (!matebook_.wireguard.interfaces.wg3.allowedIPsAsRoutes)
    (thinkbook_.wireguard.interfaces.wg3.privateKeyFile == "/run/wireguard-key")
    (thinkbook_.wireguard.interfaces.wg3.generatePrivateKeyFile == false)

    (aliyun_.wireguard.interfaces.wg3.ips == [ "10.100.3.3/24" ])
    (aliyun_.wireguard.interfaces.wg3.listenPort == 51820)
    (aliyun_.wireguard.interfaces.wg3.allowedIPsAsRoutes)
    (peersByKey_ aliyun_.wireguard.interfaces.wg3.peers == expectedHubPeers_)
    (aliyun_.wireguard.interfaces.wg5.listenPort == null)
    (!aliyun_.wireguard.interfaces.wg5.allowedIPsAsRoutes)
    (
      aliyun_.wireguard.interfaces.wg5.peers == [
        {
          publicKey = "key-backup";
          allowedIPs = [ "10.100.5.0/24" ];
          endpoint = "[2001:db8::5]:51821";
          persistentKeepalive = 25;
        }
      ]
    )
    (backup_.wireguard.interfaces.wg5.listenPort == 51821)
    (backup_.wireguard.interfaces.wg5.allowedIPsAsRoutes)
    (!backup_.wireguard.interfaces.wg3.allowedIPsAsRoutes)
    (builtins.length backup_.wireguard.interfaces.wg5.peers == 3)
    (
      (peersByKey_ backup_.wireguard.interfaces.wg5.peers)."key-aliyun".allowedIPs == [ "10.100.5.3/32" ]
    )
    (aliyun_.firewall.allowedUDPPorts == [ 51820 ])
    (backup_.firewall.allowedUDPPorts == [ 51821 ])
    (!(thinkbook_.firewall ? allowedUDPPorts))

    (lib.hasInfix ''iifname "wg3" oifname "wg3" meta nfproto ipv4 accept'' (isolationRules_ aliyun_))
    (!lib.hasInfix ''iifname "wg5" oifname "wg5" meta nfproto ipv4 accept'' (isolationRules_ aliyun_))
    (lib.hasInfix ''iifname "wg5" oifname "wg5" meta nfproto ipv4 accept'' (isolationRules_ backup_))
    (!lib.hasInfix ''iifname "wg3" oifname "wg3" meta nfproto ipv4 accept'' (isolationRules_ backup_))
    (!lib.hasInfix "meta nfproto ipv4 accept" (isolationRules_ thinkbook_))
    (lib.hasInfix ''iifname { "wg3", "wg5" } drop'' (isolationRules_ aliyun_))
    (lib.hasInfix ''oifname { "wg3", "wg5" } drop'' (isolationRules_ thinkbook_))
    (lib.hasInfix "priority -10; policy accept;" (isolationRules_ matebook_))

    (builtins.length (builtins.attrNames sshTargets_.hosts) == 11)
    (builtins.length (builtins.attrNames sshTargets_.knownHosts) == 5)
    (
      sshTargets_.hosts."aliyun.thinkbook" == {
        order = 1000;
        HostName = "10.100.3.2";
        HostKeyAlias = "thinkbook";
      }
    )
    (sshTargets_.hosts."aliyun.aliyun".order == 1001)
    (sshTargets_.hosts."aliyun.matebook".order == 1002)
    (sshTargets_.hosts."aliyun.backup".order == 1003)
    (sshTargets_.hosts."backup.thinkbook".order == 1004)
    (sshTargets_.hosts."backup.matebook".order == 1006)
    (sshTargets_.hosts."backup.matebook".HostName == "10.100.5.4")
    (
      sshTargets_.hosts."backup.matebook".HostKeyAlias == sshTargets_.hosts."aliyun.matebook".HostKeyAlias
    )
    (
      sshTargets_.hosts.aliyun == {
        order = 1008;
        HostName = "203.0.113.3";
        HostKeyAlias = "aliyun";
      }
    )
    (sshTargets_.hosts.backup.order == 1009)
    (sshTargets_.hosts.backup.HostName == "2001:db8::5")
    (sshTargets_.hosts.public-only.order == 1010)
    (sshTargets_.hosts.public-only.HostName == "203.0.113.10")
    (sshTargets_.hosts.aliyun.HostKeyAlias == sshTargets_.hosts."backup.aliyun".HostKeyAlias)
    (sshTargets_.knownHosts.matebook.publicKey == "ssh-ed25519 matebook-host-key")
    (
      builtins.attrNames sshTargets_.knownHosts == [
        "aliyun"
        "backup"
        "matebook"
        "public-only"
        "thinkbook"
      ]
    )
    (builtins.all (
      settings_:
      builtins.attrNames settings_ == [
        "HostKeyAlias"
        "HostName"
        "order"
      ]
    ) (builtins.attrValues sshTargets_.hosts))
    (
      hosts.mkSshTargets {
        registry = { };
        topology = { };
      } == {
        hosts = { };
        knownHosts = { };
      }
    )
    (
      (hosts.mkSshTargets {
        registry = sshRegistry_;
        topology = singleHubTopology_;
        baseOrder = 1200;
      }).hosts."aliyun.thinkbook".order == 1200
    )
    (
      builtins.attrNames publicSshTargets_.hosts == [
        "aliyun"
        "backup"
        "public-only"
      ]
    )
    (builtins.attrNames publicSshTargets_.knownHosts == builtins.attrNames publicSshTargets_.hosts)
    (publicSshTargets_.hosts.aliyun.order == 1000)
    (publicSshTargets_.hosts.public-only.order == 1002)
    (publicSshTargets_.knownHosts.public-only.publicKey == "ssh-ed25519 public-only-host-key")
    (!(builtins.tryEval (builtins.deepSeq missingPublicKeySshTargets_.knownHosts true)).success)
    (!(builtins.tryEval (builtins.deepSeq missingKeySshTargets_.knownHosts true)).success)
    (!(builtins.tryEval (builtins.deepSeq missingIdentitySshTargets_.knownHosts true)).success)
  ];

in
assert builtins.all (check: check) checks_;
runCommand "nixos-host-functions" { } ''
  touch $out
''
