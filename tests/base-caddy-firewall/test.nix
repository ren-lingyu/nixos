{
  evaluateBase,
  lib,
  runCommand,
  hostNetworkFixture,
  caddyModule,
}:
let
  inherit (hostNetworkFixture) wireguardHosts_ noHubRegistry_ mkNetworks_;
  aliyun_ = mkNetworks_ wireguardHosts_ "aliyun";
  evalFirewall_ =
    {
      registry ? wireguardHosts_,
      hostName ? "aliyun",
      restrictOutput ? true,
      caddy ? true,
      extraRules ? [ ],
      extraModules ? [ ],
    }:
    evaluateBase {
      inherit registry hostName;
      wireguardPrivateKey = ./test.nix;
      modules = [
        caddyModule
        {
          self.wireguard.firewall.restrictOutput = restrictOutput;
          age.secrets = lib.optionalAttrs (registry.${hostName}.wireguard != null) {
            wireguard.path = "/run/wireguard-key";
          };
          self.workloads.caddy = lib.mkMerge [
            { enable = caddy; }
            (lib.mkIf caddy {
              ip = "10.100.3.2";
              port = 18000;
              networkInterface = "wg3";
            })
          ];
        }
      ]
      ++ extraModules
      ++ map (rule: { self.wireguard.firewall.extraOutputAllowRules = rule; }) extraRules;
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

  externalInterfaceCheck_ =
    let
      config = evalFirewall_ {
        extraModules = [ { networking.wireguard.interfaces.wgExternal = { }; } ];
      };
      inherit (config.networking.nftables) tables;
      hostOutput = tables.wireguard-egress.content;
      caddyOutput = tables.workload-caddy-egress.content;
      managedJump = ''oifname { "wg3", "wg5" } jump restricted-output'';
    in
    config.networking.wireguard.interfaces ? wgExternal
    &&
      config.self.wireguard.managedInterfaces == [
        "wg3"
        "wg5"
      ]
    && lib.hasInfix managedJump hostOutput
    && lib.hasInfix "meta skuid ${toString config.ids.uids.caddy} ${managedJump}" caddyOutput
    && lib.hasInfix ''oifname "wg3" ip daddr 10.100.3.2 tcp dport 18000 accept'' caddyOutput
    && !lib.hasInfix "wgExternal" hostOutput
    && !lib.hasInfix "wgExternal" caddyOutput;

  isolationRules_ = config: config.nftables.tables."wireguard-isolation".content;
  checks_ = [
    externalInterfaceCheck_
    (firewall_.age.secrets.wireguard.rekeyFile == ./test.nix)
    (firewall_.boot.kernel.sysctl."net.ipv4.ip_forward" == 1)
    (noHubFirewall_.age.secrets.wireguard.rekeyFile == ./test.nix)
    ((noHubFirewall_.boot.kernel.sysctl."net.ipv4.ip_forward" or null) != 1)
    (!(excludedFirewall_.age.secrets ? wireguard))
    (firewall_.networking.wireguard.interfaces.wg3.privateKeyFile == "/run/wireguard-key")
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
    (lib.hasInfix "${firewall_.self.wireguard.firewall.extraOutputAllowRules}\n\n  reject" hostOutput_)
    (!(unrestricted_.networking.nftables.tables ? wireguard-egress))
    (unrestricted_.networking.nftables.tables.workload-caddy-egress.content == caddyOutput_)
    (withoutCaddy_.self.wireguard.firewall.extraOutputAllowRules == "")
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
  ];

in
assert builtins.all (check: check) checks_;
runCommand "nixos-base-caddy-firewall" { } ''
  touch $out
''
