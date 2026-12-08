{
  lib,
  runCommand,
  constructors,
  types,
}:
let
  inherit (lib) mkOption;
  inherit (lib.types)
    attrsOf
    deferredModule
    listOf
    str
    ;

  markers = mkOption {
    type = listOf str;
    default = [ ];
  };

  osFixture = { config, ... }: {
    options = {
      inherit markers;
      self.host = mkOption {
        type = types.host;
        readOnly = true;
      };
      self.users = mkOption {
        type = lib.types.lazyAttrsOf lib.types.raw;
        readOnly = true;
      };
      users.users = mkOption {
        type = attrsOf (
          lib.types.submodule {
            options = {
              uid = mkOption { type = lib.types.int; };
              name = mkOption { type = str; };
              home = mkOption { type = str; };
              createHome = mkOption { type = lib.types.bool; };
              isNormalUser = mkOption { type = lib.types.bool; };
            };
          }
        );
        default = { };
      };
      home-manager = {
        users = mkOption {
          type = attrsOf (
            lib.types.submoduleWith { modules = [ hmFixture ] ++ config.home-manager.sharedModules; }
          );
          default = { };
        };
        sharedModules = mkOption {
          type = listOf deferredModule;
          default = [ ];
        };
      };
      self.features.alpha = {
        enable = lib.mkEnableOption "OS alpha";
        markers = markers;
      };
      self.workloads.service.enable = lib.mkEnableOption "workload";
    };
  };

  hmFixture = {
    options = {
      inherit markers;
      home = {
        uid = mkOption { type = lib.types.int; };
        username = mkOption { type = str; };
        homeDirectory = mkOption { type = str; };
      };
      self.features.alpha = {
        enable = lib.mkEnableOption "HM alpha";
        markers = markers;
        profileUid = mkOption { type = lib.types.int; };
        inputs = mkOption {
          type = listOf str;
          default = [ ];
        };
      };
    };
    config = {
      _module.args.customArg = "native-argument";
    };
  };

  callHost = constructors.callHost {
    base = {
      nixosModule = {
        imports = [ osFixture ];
        markers = [ "base" ];
      };
      mkAccountSecretsModule = _: _: { };
      homeModule._module.args.marker = "argument";
      homeModule.markers = [ "shared" ];
    };
    mkHostNetworkModule = _: { };
  };
  first = callHost "first" {
    number = 1;
    users = {
      first = 1000;
      second = 1001;
    };
    monitors.panel = {
      role = "default";
      mode = {
        width = 1920;
        height = 1080;
      };
    };
    identity.rootAccess = true;
    nixosModule.markers = [ "host" ];
  };

  alpha = constructors.callFeature "alpha" {
    nixosModule = {
      markers = [ "os-implementation" ];
    };
    homeModule = {
      markers = [ "hm-implementation" ];
    };
  };
  service = constructors.callWorkload "service" { nixosModule.markers = [ "workload" ]; };
  profile = constructors.callUser "profile" {
    identity.keys.age.private.key = ./test.nix;
    secrets.cloud.key.rekeyFile = ./test.nix;
    homeModule.markers = [ "profile" ];
    featureModules = {
      alpha =
        {
          config,
          lib,
          marker,
          customArg,
          ...
        }:
        {
          profileUid = config.home.uid;
          inputs = lib.mkBefore [
            marker
            customArg
          ];
        };
      absent = throw "Unselected profile contribution must not be forced";
    };
  };
  noIdentity = constructors.callUser "no-identity" { homeModule = { }; };
  staticUser = constructors.callUser "static" {
    homeModule = throw "User static data forced homeModule";
    featureModules = throw "User static data forced featureModules";
  };
  firstAccount = profile {
    username = "first";
    features.alpha = alpha {
      inputs = [ "consumer" ];
      markers = [ "hm-consumer" ];
    };
  };
  secondAccount = profile { username = "second"; };
  description = first {
    features.alpha = alpha { markers = [ "os-consumer" ]; };
    workloads.service = service { };
    users = {
      first = firstAccount;
      second = secondAccount;
    };
  };
  evaluate = description: (lib.evalModules { modules = [ description.nixosModule ]; }).config;
  os = evaluate description;
  redefinedHost =
    (lib.evalModules {
      modules = [
        description.nixosModule
        { self.host.number = lib.mkForce 42; }
      ];
    }).config.self.host;
  hmFor = system: uid: system.home-manager.users.${uid};
  hm = hmFor os;
  reused = hmFor (evaluate (first {
    users.second = profile {
      username = "second";
      features.alpha = alpha { };
    };
  })) "1001";
  reassigned = (first.override { users.first = 1234; }) { users.first = firstAccount; };
  reassignedOS = evaluate reassigned;
  disabled = evaluate (first { });
  factsOf =
    args: (first.override (args // { nixosModule = throw "Host facts forced nixosModule"; })).facts;
  peer = {
    publicKey = "fixture";
    privateKey = ./test.nix;
  };
  hub = peer // {
    listenPort = 51820;
    endpoint = {
      address = "example.invalid";
      port = 51821;
    };
  };
  fails = value: !(builtins.tryEval (builtins.deepSeq value true)).success;
  failsDescription = value: !(builtins.tryEval value).success;
in
assert
  lib.sort builtins.lessThan os.markers == [
    "base"
    "host"
    "os-implementation"
    "workload"
  ];
assert
  os.self.host.users == {
    first = 1000;
    second = 1001;
  };
assert os.self.host == first.facts;
assert reassignedOS.self.host == reassigned.facts;
assert fails redefinedHost;
assert os.self.host.monitors.panel.mode.width == 1920;
assert os.self.host.monitors.panel.name == "panel";
assert os.self.host.monitors.panel.mode.refresh == null;
assert os.self.host.monitors.panel.scale == null;
assert os.self.host.identity.rootAccess;
assert os.self.host.identity.keys.ssh == null;
assert reassignedOS.self.host.users.first == 1234;
assert os.self.features.alpha.enable && os.self.workloads.service.enable;
assert os.self.features.alpha.markers == [ "os-consumer" ];
assert
  builtins.attrNames os.self.users == [
    "first"
    "second"
  ];
assert os.self.users.first.uid == 1000;
assert os.self.users.first.username == "first";
assert os.self.users.second.homeDirectory == "/home/second";
assert os.self.users.first.features.alpha.profileUid == 1000;
assert os.users.users."1000".uid == 1000;
assert os.users.users."1000".name == "first";
assert os.users.users."1001".home == "/home/second";
assert builtins.attrNames reassigned.users == [ "1234" ];
assert builtins.attrNames reassignedOS.self.users == [ "first" ];
assert reassignedOS.self.users.first.uid == 1234;
assert reassignedOS.self.users.first.features.alpha.profileUid == 1234;
assert builtins.attrNames reassignedOS.users.users == [ "1234" ];
assert builtins.attrNames reassignedOS.home-manager.users == [ "1234" ];
assert reassignedOS.users.users."1234".uid == 1234;
assert reassignedOS.users.users."1234".name == "first";
assert (hmFor reassignedOS "1234").home.uid == 1234;
assert (hmFor reassignedOS "1234").self.features.alpha.profileUid == 1234;
assert
  staticUser.profile == {
    name = "static";
    identity.keys = {
      age = null;
      ssh = null;
    };
  };
assert staticUser.secrets == { };
assert noIdentity.profile.identity.keys.age == null;
assert noIdentity.profile.identity.keys.ssh == null;
assert first.facts.identity.keys.ssh == null;
assert
  (first.override { identity.keys.ssh.type = "fixture-type"; }).facts.identity.keys.ssh.type
  == "fixture-type";
assert
  (noIdentity.override { identity.keys.ssh.type = "fixture-type"; }).profile.identity.keys.ssh.type
  == "fixture-type";
assert builtins.all
  (
    ssh:
    fails ((first.override { identity.keys.ssh = ssh; }).facts.identity.keys.ssh)
    && fails ((noIdentity.override { identity.keys.ssh = ssh; }).profile.identity.keys.ssh)
  )
  [
    { }
    { type = null; }
    { type = ""; }
    { type = 1; }
  ];
assert !(profile.profile.identity.keys.age ? type);
assert !(first.facts.identity.keys ? age);
assert builtins.all (identity: fails (noIdentity.override { inherit identity; }).profile) [
  { keys.age.public.key = 42; }
  { keys.age.private.path = ""; }
  { keys.age.type = "age"; }
  {
    keys.ssh = {
      type = "ed25519";
      public.ageRecipient = 42;
    };
  }
  { keys.unknown = { }; }
];
assert (hm "1000").home.uid == 1000;
assert (hm "1000").home.username == "first";
assert (hm "1000").self.features.alpha.enable;
assert (hm "1000").self.features.alpha.profileUid == 1000;
assert
  (hm "1000").self.features.alpha.inputs == [
    "argument"
    "native-argument"
    "consumer"
  ];
assert (hm "1000").self.features.alpha.markers == [ "hm-consumer" ];
assert reused.self.features.alpha.profileUid == 1001;
assert
  lib.sort builtins.lessThan (hm "1000").markers == [
    "hm-implementation"
    "profile"
    "shared"
  ];
assert !(hm "1001").self.features.alpha.enable;
assert
  lib.sort builtins.lessThan (hm "1001").markers == [
    "profile"
    "shared"
  ];
assert !disabled.self.features.alpha.enable && !disabled.self.workloads.service.enable;
assert disabled.self.users == { };
assert disabled.users.users == { };
assert disabled.home-manager.users == { };
assert failsDescription (first {
  users."1000" = firstAccount;
});
assert failsDescription (first {
  users.missing = firstAccount;
});
assert failsDescription ((first.override { users.first = 999; }) { users.first = firstAccount; });
assert failsDescription (
  (first.override { users.first = "1000"; }) { users.first = firstAccount; }
);
assert failsDescription (
  (first.override {
    users = {
      first = 1000;
      second = 1000;
    };
  })
    {
      users = {
        first = firstAccount;
        second = secondAccount;
      };
    }
);
assert failsDescription (first {
  users = {
    first = firstAccount;
    second = firstAccount;
  };
});
assert firstAccount.homeDirectory == "/home/first";
assert
  (profile {
    username = "first";
    homeDirectory = "/srv/first";
  }).homeDirectory == "/srv/first";
assert builtins.all
  (
    username:
    failsDescription (profile {
      inherit username;
      homeDirectory = "/srv/first";
    })
  )
  [
    ""
    null
    1
  ];
assert builtins.all
  (
    homeDirectory:
    failsDescription (profile {
      username = "first";
      inherit homeDirectory;
    })
  )
  [
    "relative"
    ""
    ./test.nix
    { outPath = "/srv/first"; }
    { __toString = _: "/srv/first"; }
    null
    1
  ];
assert fails ((first.override { monitors.broken.role = "default"; }).facts.monitors);
assert (factsOf { users.spare = 0; }).users.spare == 0;
assert (factsOf { wireguard = peer; }).wireguard.endpoint == null;
assert
  (factsOf {
    wireguard = hub // {
      privateKey = "fixture";
    };
  }).wireguard.endpoint == hub.endpoint;
assert builtins.all (args: fails (factsOf args)) [
  { number = 0; }
  { number = "1"; }
  { monitors.panel.role = "unknown"; }
  { monitors.panel.mode.width = 0; }
  { monitors.panel.mode.height = "1080"; }
  { monitors.panel.mode.refresh = -1.0; }
  { monitors.panel.scale = 0.0; }
  { monitors.panel.name = ""; }
  { monitors.panel.unknown = true; }
  {
    monitors = {
      first.name = "same";
      second.name = "same";
    };
  }
  {
    monitors = {
      first = {
        role = "default";
        mode = {
          width = 1920;
          height = 1080;
        };
      };
      second = {
        role = "default";
        mode = {
          width = 1920;
          height = 1080;
        };
      };
    };
  }
  { identity.rootAccess = "true"; }
  { identity.keys.age = { }; }
  {
    identity.keys.ssh = {
      type = "ed25519";
      public.key = 42;
    };
  }
  {
    wireguard = peer // {
      unknown = true;
    };
  }
  {
    wireguard = peer // {
      privateKey = {
        __toString = _: "/invalid";
      };
    };
  }

  {
    users = {
      first = 1000;
      second = 1000;
    };
  }
  { users.spare = -1; }
  { users.spare = "1000"; }
  { publicIpAddress = 42; }
  { wireguard = false; }
  { wireguard = builtins.removeAttrs peer [ "publicKey" ]; }
  {
    wireguard = peer // {
      publicKey = "";
    };
  }
  { wireguard = builtins.removeAttrs peer [ "privateKey" ]; }
  {
    wireguard = peer // {
      privateKey = "";
    };
  }
  {
    wireguard = peer // {
      listenPort = -1;
    };
  }
  {
    wireguard = hub // {
      endpoint = { };
    };
  }
  {
    wireguard = hub // {
      endpoint.address = "example.invalid";
    };
  }
  {
    wireguard = hub // {
      endpoint = hub.endpoint // {
        address = "";
      };
    };
  }
  {
    wireguard = hub // {
      endpoint = hub.endpoint // {
        port = 65536;
      };
    };
  }
  {
    wireguard = hub // {
      listenPort = null;
    };
  }
];
runCommand "nixos-configurations" { } "touch $out"
