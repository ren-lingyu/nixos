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
  rsaKey_ = {
    bits = 4096;
    path = "/etc/ssh/ssh_host_rsa_key";
    type = "rsa";
  };
  ed25519Key_ = {
    path = "/etc/ssh/ssh_host_ed25519_key";
    type = "ed25519";
  };
  identityKey_ = type: {
    inherit type;
    path = "/mock/host-identity";
  };
  ed25519Config_ = evalHostIdentity_ "ed25519" [ ];
  rsaConfig_ = evalHostIdentity_ "rsa" [ ];
  otherConfig_ = evalHostIdentity_ "ecdsa" [ ];
  checks_ = [
    (ed25519Config_.age.identityPaths == [ "/mock/host-identity" ])
    (
      ed25519Config_.services.openssh.hostKeys == [
        rsaKey_
        (identityKey_ "ed25519")
      ]
    )
    (
      rsaConfig_.services.openssh.hostKeys == [
        ed25519Key_
        (identityKey_ "rsa")
      ]
    )
    (
      otherConfig_.services.openssh.hostKeys == [
        rsaKey_
        ed25519Key_
        (identityKey_ "ecdsa")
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
