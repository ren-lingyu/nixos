{
  evaluateBase,
  lib,
  runCommand,
  hostNetworkFixture,
  hosts,
}:
let
  inherit (hostNetworkFixture) sshRegistry_ topology_;
  sshTargets_ = hosts.mkSshTargets {
    registry = sshRegistry_;
    topology = topology_;
  };

  publicSshTargets_ = hosts.mkSshTargets {
    registry = sshRegistry_;
    topology = { };
  };

  evalSshModule_ =
    enabledHostName_:
    let
      config = evaluateBase {
        registry = sshRegistry_;
        hostName = enabledHostName_;
        modules = [ { self.wireguard.firewall.restrictOutput = false; } ];
      };
    in
    {
      hosts = lib.mapAttrs (_: value: {
        inherit (value) order HostName HostKeyAlias;
      }) config.programs.ssh.hosts;
      knownHosts = lib.mapAttrs (_: value: { inherit (value) publicKey; }) config.programs.ssh.knownHosts;
    };

  evalHostIdentity_ =
    type: extra:
    evaluateBase {
      registry = sshRegistry_;
      hostName = "thinkbook";
      sshKeyType = type;
      sshPrivatePath = "/mock/host-identity";
      modules = [ { self.wireguard.firewall.restrictOutput = false; } ] ++ extra;
    };
  identityKey_ = type: {
    inherit type;
    path = "/mock/host-identity";
  };
  checks_ = [
    (builtins.all
      (
        type:
        let
          config = evalHostIdentity_ type [ ];
        in
        config.age.identityPaths == [ "/mock/host-identity" ]
        && config.services.openssh.hostKeys == [ (identityKey_ type) ]
      )
      [
        "ed25519"
        "rsa"
        "ecdsa"
      ]
    )
    (
      (evalHostIdentity_ "ed25519" [ { services.openssh.hostKeys = [ ]; } ]).services.openssh.hostKeys
      == [ ]
    )
    ((evalSshModule_ "thinkbook").hosts == sshTargets_.hosts)
    ((evalSshModule_ "thinkbook").knownHosts == sshTargets_.knownHosts)
    ((evalSshModule_ "excluded") == publicSshTargets_)
    ((evalSshModule_ "public-only") == publicSshTargets_)
  ];

in
assert builtins.all (check: check) checks_;
runCommand "nixos-base-ssh" { } ''
  touch $out
''
