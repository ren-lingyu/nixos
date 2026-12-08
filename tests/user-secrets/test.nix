{
  lib,
  runCommand,
  base,
  constructors,
  nixosSystem,
  secrets,
}:
let
  # Distinct local paths exercise declaration and delivery wiring.
  rekeyInput = ./test.nix;
  otherRekeyInput = ./test-overlay.nix;
  profile = constructors.callUser "fixture" {
    homeModule = { llib, ... }: {
      home.sessionVariables.FIXTURE_SECRET_NAME = llib.modules.secrets.userSecretName 1234 [ "root" ];
    };
    identity.keys.age.private.key = rekeyInput;
    secrets = {
      root.rekeyFile = rekeyInput;
      cloud.api.key.rekeyFile = rekeyInput;
      cloud.api.other.rekeyFile = otherRekeyInput;
      path.token.rekeyFile = rekeyInput;
      enable.rekeyFile = rekeyInput;
      empty = { };
    };
  };
  emptyProfile = constructors.callUser "empty" { homeModule = { }; };
  projectionFeature = constructors.callFeature "projection" {
    homeModule.options.self.features.projection = {
      enable = lib.mkEnableOption "fixture projection";
      value = lib.mkOption { type = lib.types.str; };
    };
  };
  fixtureHost =
    constructors.callHost
      {
        inherit base;
        mkHostNetworkModule = _: { };
      }
      "fixture"
      {
        number = 1;
        users = {
          "1000" = 1234;
          main = 1000;
          empty = 1002;
          spare = 1003;
          standalone = 1004;
        };
        identity.keys.ssh = {
          type = "ed25519";
          public.key = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAINdamAGCsQq31Uv+08lkBzoO4XLz2qYjJa8CGmj3B1Ea";
          private.path = "/etc/ssh/ssh_host_ed25519_key";
        };
        nixosModule = {
          nixpkgs.hostPlatform = "x86_64-linux";
          networking.hostName = "fixture";
          system.stateVersion = "26.11";
          users.users."1004" = {
            uid = 1004;
            name = "standalone";
            isNormalUser = true;
          };
          self = {
            bluetooth.enable = false;
            bootManager.enable = false;
            networkmanager.enable = false;
            power.enable = false;
            wireguard.firewall.restrictOutput = false;
          };
        };
      };
  host = fixtureHost {
    users = {
      "1000" = profile {
        username = "first";
        features.projection = projectionFeature { value = "fixture"; };
      };
      main = profile { username = "second"; };
      empty = emptyProfile { username = "empty"; };
    };
  };
  evaluate =
    extra:
    (nixosSystem {
      system = null;
      modules = [ host.nixosModule ] ++ extra;
    }).config;
  os = evaluate [ { age.secrets."secrets.user.1234.cloud.api.key".path = "/mock/custom-key"; } ];
  hm = os.home-manager.users;
  leaf = uid: path: os.age.secrets.${secrets.userSecretName uid path};
  fails =
    declarations:
    !(builtins.tryEval (builtins.deepSeq (profile.override { secrets = declarations; }).secrets true))
    .success;
  explicitPath = evaluate [ { home-manager.users."1234".self.secrets.key.path = "/incorrect"; } ];
  disabled = evaluate [ { users.users."1234".enable = false; } ];
in
assert
  builtins.attrNames os.self.users == [
    "1000"
    "empty"
    "main"
  ];
assert
  builtins.removeAttrs os.self.users."1000" [
    "uid"
    "username"
    "homeDirectory"
  ] == hm."1234".self;
assert os.self.users."1000".uid == 1234;
assert os.self.users."1000".username == "first";
assert os.self.users."1000".homeDirectory == "/home/first";
assert os.self.users.main.uid == 1000;
assert !(hm."1234".self ? uid);
assert !(hm."1234".self ? username);
assert !(hm."1234".self ? homeDirectory);
assert os.self.host.users.spare == 1003;
assert !(os.users.users ? "1003");
assert !(hm ? "1003");
assert os.users.users."1004".enable;
assert os.users.users."1004".uid == 1004;
assert !(os.self.users ? standalone);
assert !(hm ? "1004");
assert !disabled.users.users."1234".enable;
assert disabled.users.users."1234".isNormalUser;
assert disabled.users.users."1234".createHome;
assert disabled.self.users."1000".uid == 1234;
assert disabled.home-manager.users ? "1234";
assert builtins.hasAttr (secrets.userSecretName 1234 [ "root" ]) disabled.age.secrets;
assert os.self.users."1000".features.projection.enable;
assert os.self.users."1000".features.projection.value == "fixture";
assert os.self.users."1000".secrets.cloud.api.key.path == "/mock/custom-key";
assert os.self.users.main.secrets == hm."1000".self.secrets;
assert os.self.users.empty.secrets == { };
assert os.self.users."1000".identity.keys.age == null;
assert os.users.users."1234".uid == 1234;
assert os.users.users."1234".name == "first";
assert os.users.users."1000".uid == 1000;
assert os.users.users."1000".name == "second";
assert hm."1234".home.sessionVariables.FIXTURE_SECRET_NAME == "secrets.user.1234.root";
assert
  secrets.userSecretName 1234 [
    "a"
    "b"
  ] == secrets.userSecretName "1234" [
    "a"
    "b"
  ];
assert hm."1002".self.secrets == { };
assert
  builtins.length (lib.filter (lib.hasPrefix "secrets.user.") (builtins.attrNames os.age.secrets))
  == 10;
assert
  (leaf "1234" [
    "cloud"
    "api"
    "key"
  ]).rekeyFile == rekeyInput;
assert
  (leaf "1234" [
    "cloud"
    "api"
    "key"
  ]).owner == "first";
assert
  (leaf "1234" [
    "cloud"
    "api"
    "key"
  ]).group == "root";
assert
  (leaf "1234" [
    "cloud"
    "api"
    "key"
  ]).mode == "0400";
assert
  (leaf "1000" [
    "cloud"
    "api"
    "other"
  ]).owner == "second";
assert
  (leaf "1000" [
    "cloud"
    "api"
    "other"
  ]).rekeyFile == otherRekeyInput;
assert hm."1234".self.secrets.cloud.api.key == { path = "/mock/custom-key"; };
assert
  hm."1234".self.secrets.cloud.api.other == {
    inherit
      (leaf "1234" [
        "cloud"
        "api"
        "other"
      ])
      path
      ;
  };
assert hm."1234".self.secrets.root.path == (leaf "1234" [ "root" ]).path;
assert
  hm."1234".self.secrets.path.token.path == (leaf "1234" [
    "path"
    "token"
  ]).path;
assert hm."1234".self.secrets.enable.path == (leaf "1234" [ "enable" ]).path;
assert
  hm."1000".self.secrets.cloud.api.other.path == (leaf "1000" [
    "cloud"
    "api"
    "other"
  ]).path;
assert !(hm."1234".self.secrets ? empty);
assert !(hm."1000".self.secrets ? empty);
assert os.age.secrets.${secrets.userAgeSecretName "1234"}.owner == "first";
assert hm."1234".self.identity.keys.age == null;
assert hm."1234".self.identity.keys.ssh == null;
assert hm."1002".self.identity.keys.age == null;
assert hm."1002".self.identity.keys.ssh == null;
assert os.age.secrets.${secrets.userAgeSecretName "1000"}.owner == "second";
assert !(builtins.hasAttr (secrets.userAgeSecretName "1002") os.age.secrets);
assert fails { "a.b".rekeyFile = rekeyInput; };
assert fails { "a/b".rekeyFile = rekeyInput; };
assert fails { "".rekeyFile = rekeyInput; };
assert fails { rekeyFile.rekeyFile = rekeyInput; };
assert fails { key = "not a node"; };
assert fails { key.rekeyFile = 42; };
assert fails { key.rekeyFile = toString rekeyInput; };
assert fails { key.rekeyFile = "/mock/encrypted.age"; };
assert fails { key.child."bad.name".rekeyFile = rekeyInput; };
assert fails { key.child.rekeyFile.rekeyFile = rekeyInput; };
assert (profile.override { secrets = { }; }).secrets == { };
assert (profile.override { secrets.empty = { }; }).secrets == { empty = { }; };
assert fails { key.path = "/not-a-leaf"; };
assert fails {
  key = {
    rekeyFile = rekeyInput;
    child.rekeyFile = rekeyInput;
  };
};
assert
  !(builtins.tryEval (builtins.deepSeq explicitPath.home-manager.users."1234".self.secrets true))
  .success;
runCommand "user-secrets" { } "touch $out"
