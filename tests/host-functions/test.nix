{
  lib,
  runCommand,
  hosts,
  base,
  callHost,
  caddyModule,
  identity,
  secrets,
  types,
  nixosSystem,
}:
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
  noHubTopology_ = hosts.mkWireGuardTopology { registry = noHubRegistry_; };

  singleHub_ = mkNetworks_ singleHubRegistry_ "thinkbook";
  thinkbook_ = mkNetworks_ wireguardHosts_ "thinkbook";
  aliyun_ = mkNetworks_ wireguardHosts_ "aliyun";
  backup_ = mkNetworks_ wireguardHosts_ "backup";
  matebook_ = mkNetworks_ wireguardHosts_ "matebook";
  noHub_ = mkNetworks_ noHubRegistry_ "thinkbook";

  baseFixture_ = {
    nixpkgs.hostPlatform = "x86_64-linux";
    system.stateVersion = "26.11";
    base = {
      bluetooth.enable = false;
      bootManager.enable = false;
      networkmanager.enable = false;
      power.enable = false;
    };
  };
  evaluateBase_ =
    {
      registry,
      hostName,
      modules,
    }:
    let
      entry = registry.${hostName};
      fixtureHost =
        callHost
          {
            inherit base;
            hostRegistry = registry;
            hostTopology = hosts.mkWireGuardTopology { inherit registry; };
            specialArgs.llib = {
              inherit
                hosts
                identity
                secrets
                types
                ;
            };
          }
          hostName
          {
            inherit (entry) number;
            publicIpAddress = entry.publicIpAddress or null;
            wireguard =
              if entry.wireguard == null then null else entry.wireguard // { privateKey = ./test.nix; };
            identity.keys.ssh = {
              public.key = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAINdamAGCsQq31Uv+08lkBzoO4XLz2qYjJa8CGmj3B1Ea";
              private.path = "/etc/ssh/ssh_host_ed25519_key";
            };
            nixosModule = baseFixture_;
          };
      host = fixtureHost { };
    in
    (nixosSystem {
      system = null;
      inherit (host) specialArgs;
      modules = [ host.nixosModule ] ++ modules;
    }).config;

  evalFirewall_ =
    {
      registry ? wireguardHosts_,
      hostName ? "aliyun",
      restrictOutput ? true,
      caddy ? true,
      extraRules ? [ ],
    }:
    evaluateBase_ {
      inherit registry hostName;
      modules = [
        caddyModule
        {
          base.wireguard.firewall.restrictOutput = restrictOutput;
          age.secrets = lib.optionalAttrs (registry.${hostName}.wireguard != null) {
            wireguard.path = "/run/wireguard-key";
          };
          workloads.caddy = lib.mkMerge [
            { enable = caddy; }
            (lib.mkIf caddy {
              ip = "10.100.3.2";
              port = 18000;
              networkInterface = "wg3";
            })
          ];
        }
      ]
      ++ map (rule: { base.wireguard.firewall.extraOutputAllowRules = rule; }) extraRules;
    };

  firewall_ = evalFirewall_ { extraRules = [ extraAllow_ ]; };
  unrestricted_ = evalFirewall_ { restrictOutput = false; };
  withoutCaddy_ = evalFirewall_ { caddy = false; };
  excludedFirewall_ = evalFirewall_ { hostName = "excluded"; };
  noHubFirewall_ = evalFirewall_ {
    registry = noHubRegistry_;
    hostName = "thinkbook";
  };

  hostOutput_ = firewall_.networking.nftables.tables.wireguard-egress.content;
  caddyOutput_ = firewall_.networking.nftables.tables.workload-caddy-egress.content;
  caddyAllow_ = ''meta skuid ${toString firewall_.ids.uids.caddy} oifname "wg3" ip daddr 10.100.3.2 tcp dport 18000 accept'';
  extraAllow_ = ''oifname "wg5" ip daddr 10.100.5.4 tcp dport 1234 accept'';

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

  evalSshModule_ =
    enabledHostName_:
    let
      config = evaluateBase_ {
        registry = sshRegistry_;
        hostName = enabledHostName_;
        modules = [ { base.wireguard.firewall.restrictOutput = false; } ];
      };
    in
    {
      hosts = lib.mapAttrs (_: value: {
        inherit (value) order HostName HostKeyAlias;
      }) config.programs.ssh.hosts;
      knownHosts = lib.mapAttrs (_: value: { inherit (value) publicKey; }) config.programs.ssh.knownHosts;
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

  checks_ = [
    (mkNetworks_ wireguardHosts_ "excluded" == { })

    (
      hosts.getManagedWireGuardInterfaces {
        topology = topology_;
        hostName = "aliyun";
      } == [
        "wg3"
        "wg5"
      ]
    )
    (
      hosts.getManagedWireGuardInterfaces {
        topology = singleHubTopology_;
        hostName = "thinkbook";
      } == [ "wg3" ]
    )
    (
      hosts.getManagedWireGuardInterfaces {
        topology = topology_;
        hostName = "excluded";
      } == [ ]
    )
    (
      hosts.getManagedWireGuardInterfaces {
        topology = noHubTopology_;
        hostName = "thinkbook";
      } == [ ]
    )
    (lib.hasInfix ''oifname { "wg3", "wg5" } jump restricted-output'' hostOutput_)
    (lib.hasInfix ''meta skuid ${toString firewall_.ids.uids.caddy} oifname { "wg3", "wg5" } jump restricted-output'' caddyOutput_)
    (lib.hasInfix caddyAllow_ hostOutput_)
    (lib.hasInfix extraAllow_ hostOutput_)
    (!lib.hasInfix extraAllow_ caddyOutput_)
    (lib.hasInfix ''oifname "wg3" ip daddr 10.100.3.2 tcp dport 18000 accept'' caddyOutput_)
    (builtins.all (content: lib.hasInfix "ct direction reply ct state established accept" content) [
      hostOutput_
      caddyOutput_
    ])
    (builtins.all
      (
        content:
        lib.hasInfix "ct direction reply ct state related meta l4proto { icmp, ipv6-icmp } accept" content
      )
      [
        hostOutput_
        caddyOutput_
      ]
    )
    (lib.hasInfix "${firewall_.base.wireguard.firewall.extraOutputAllowRules}\n\n  reject" hostOutput_)
    (!(unrestricted_.networking.nftables.tables ? wireguard-egress))
    (unrestricted_.networking.nftables.tables.workload-caddy-egress.content == caddyOutput_)
    (withoutCaddy_.base.wireguard.firewall.extraOutputAllowRules == "")
    (withoutCaddy_.networking.nftables.tables ? wireguard-egress)
    (!(withoutCaddy_.networking.nftables.tables ? workload-caddy-egress))
    (builtins.all (name: !(builtins.hasAttr name excludedFirewall_.networking.nftables.tables)) [
      "wireguard-egress"
      "workload-caddy-egress"
      "wireguard-isolation"
    ])
    (builtins.all (name: !(builtins.hasAttr name noHubFirewall_.networking.nftables.tables)) [
      "wireguard-egress"
      "workload-caddy-egress"
      "wireguard-isolation"
    ])
    (firewall_.networking.nftables.tables.wireguard-isolation.content == isolationRules_ aliyun_)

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
    ((evalSshModule_ "thinkbook").hosts == sshTargets_.hosts)
    ((evalSshModule_ "thinkbook").knownHosts == sshTargets_.knownHosts)
    ((evalSshModule_ "excluded") == publicSshTargets_)
    ((evalSshModule_ "public-only") == publicSshTargets_)
  ];

in
assert builtins.all (check: check) checks_;
runCommand "nixos-host-functions" { } ''
  touch $out
''
