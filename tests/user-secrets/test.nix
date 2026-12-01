{
  lib,
  runCommand,
  resources,
  nixosSystem,
  secrets,
  identity,
}:
let
  ciphertext = resources.users.lingyu.secrets.nutstore.user.rekeyFile;
  otherCiphertext = resources.users.lingyu.secrets.nutstore.pass.rekeyFile;
  profile = resources.users.callUser "fixture" {
    homeModule = { };
    identity.keys.age.private.key = ciphertext;
    secrets = {
      root.rekeyFile = ciphertext;
      cloud.api.key.rekeyFile = ciphertext;
      cloud.api.other.rekeyFile = otherCiphertext;
      path.token.rekeyFile = ciphertext;
      enable.rekeyFile = ciphertext;
      empty = { };
    };
  };
  host =
    (resources.hosts.aliyun.override {
      users = {
        "1000" = 1000;
        second = 1001;
        empty = 1002;
      };
    })
      {
        users = {
          "1000" = profile { username = "first"; };
          "1001" = profile { username = "second"; };
          "1002" = resources.users.minimal { username = "empty"; };
        };
      };
  evaluate =
    extra:
    (nixosSystem {
      system = null;
      inherit (host) specialArgs;
      modules = [ host.nixosModule ] ++ extra;
    }).config;
  os = evaluate [ { age.secrets."secrets.user.1000.cloud.api.key".path = "/mock/custom-key"; } ];
  hm = os.home-manager.users;
  leaf = uid: path: os.age.secrets.${secrets.userSecretName uid path};
  fails =
    declarations:
    !(builtins.tryEval (builtins.deepSeq (profile.override { secrets = declarations; }).secrets true))
    .success;
  explicitPath = evaluate [ { home-manager.users."1000".secrets.key.path = "/incorrect"; } ];
in
assert
  secrets.userSecretName 1000 [
    "a"
    "b"
  ] == secrets.userSecretName "1000" [
    "a"
    "b"
  ];
assert hm."1002".secrets == { };
assert
  builtins.length (lib.filter (lib.hasPrefix "secrets.user.") (builtins.attrNames os.age.secrets))
  == 10;
assert
  (leaf "1000" [
    "cloud"
    "api"
    "key"
  ]).rekeyFile == ciphertext;
assert
  (leaf "1000" [
    "cloud"
    "api"
    "key"
  ]).owner == "first";
assert
  (leaf "1000" [
    "cloud"
    "api"
    "key"
  ]).group == "root";
assert
  (leaf "1000" [
    "cloud"
    "api"
    "key"
  ]).mode == "0400";
assert
  (leaf "1001" [
    "cloud"
    "api"
    "other"
  ]).owner == "second";
assert
  (leaf "1001" [
    "cloud"
    "api"
    "other"
  ]).rekeyFile == otherCiphertext;
assert hm."1000".secrets.cloud.api.key == { path = "/mock/custom-key"; };
assert
  hm."1000".secrets.cloud.api.other == {
    inherit
      (leaf "1000" [
        "cloud"
        "api"
        "other"
      ])
      path
      ;
  };
assert hm."1000".secrets.root.path == (leaf "1000" [ "root" ]).path;
assert
  hm."1000".secrets.path.token.path == (leaf "1000" [
    "path"
    "token"
  ]).path;
assert hm."1000".secrets.enable.path == (leaf "1000" [ "enable" ]).path;
assert
  hm."1001".secrets.cloud.api.other.path == (leaf "1001" [
    "cloud"
    "api"
    "other"
  ]).path;
assert !(hm."1000".secrets ? empty);
assert !(hm."1001".secrets ? empty);
assert os.age.secrets.${identity.userAgeSecretName "1000"}.owner == "first";
assert os.age.secrets.${identity.userAgeSecretName "1001"}.owner == "second";
assert !(builtins.hasAttr (identity.userAgeSecretName "1002") os.age.secrets);
assert fails { "a.b".rekeyFile = ciphertext; };
assert fails { "a/b".rekeyFile = ciphertext; };
assert fails { "".rekeyFile = ciphertext; };
assert fails { rekeyFile.rekeyFile = ciphertext; };
assert fails { key = "not a node"; };
assert fails { key.rekeyFile = 42; };
assert fails { key.path = "/not-a-leaf"; };
assert fails {
  key = {
    rekeyFile = ciphertext;
    child.rekeyFile = ciphertext;
  };
};
assert
  !(builtins.tryEval (builtins.deepSeq explicitPath.home-manager.users."1000".secrets true)).success;
runCommand "user-secrets" { } "touch $out"
