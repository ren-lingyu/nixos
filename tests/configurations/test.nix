{
  lib,
  runCommand,
  constructors,
  hosts,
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

  osFixture = {
    options = {
      inherit markers;
      accountMetadata = mkOption { type = lib.types.raw; };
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
          type = attrsOf deferredModule;
          default = { };
        };
        sharedModules = mkOption {
          type = listOf deferredModule;
          default = [ ];
        };
        extraSpecialArgs = mkOption {
          type = attrsOf lib.types.raw;
          default = { };
        };
      };
      features.alpha = {
        enable = lib.mkEnableOption "OS alpha";
        markers = markers;
      };
      workloads.service.enable = lib.mkEnableOption "workload";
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
      features.alpha = {
        enable = lib.mkEnableOption "HM alpha";
        markers = markers;
        profileUid = mkOption { type = lib.types.int; };
        inputs = mkOption {
          type = listOf str;
          default = [ ];
        };
      };
    };
    config._module.args.customArg = "native-argument";
  };

  callHost = constructors.callHost {
    base = {
      nixosModule = {
        imports = [
          osFixture
          ({ accounts, ... }: { accountMetadata = accounts; })
        ];
        markers = [ "base" ];
      };
      homeModule.markers = [ "shared" ];
    };
    inherit hostRegistry;
    hostTopology = hosts.mkWireGuardTopology { registry = hostRegistry; };
    specialArgs.marker = "argument";
  };
  hostRegistry.first = first.facts;
  first = callHost "first" {
    number = 1;
    users = {
      first = 1000;
      second = 1001;
    };
    nixosModule = { host, hostRegistry, ... }: {
      markers = [
        host.name
        (toString hostRegistry.first.number)
      ];
    };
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
  evaluate =
    description:
    (lib.evalModules {
      inherit (description) specialArgs;
      modules = [ description.nixosModule ];
    }).config;
  os = evaluate description;
  hmFor =
    system: uid:
    (lib.evalModules {
      specialArgs = system.home-manager.extraSpecialArgs;
      modules = [
        hmFixture
        system.home-manager.users.${uid}
      ]
      ++ system.home-manager.sharedModules;
    }).config;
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
  fails = value: !(builtins.tryEval (builtins.deepSeq value true)).success;
  failsDescription = value: !(builtins.tryEval value).success;
in
assert
  lib.sort builtins.lessThan os.markers == [
    "1"
    "base"
    "first"
    "os-implementation"
    "workload"
  ];
assert os.features.alpha.enable && os.workloads.service.enable;
assert os.features.alpha.markers == [ "os-consumer" ];
assert os.users.users."1000".uid == 1000;
assert os.users.users."1000".name == "first";
assert os.users.users."1001".home == "/home/second";
assert builtins.attrNames reassigned.users == [ "1234" ];
assert builtins.attrNames reassignedOS.users.users == [ "1234" ];
assert builtins.attrNames reassignedOS.home-manager.users == [ "1234" ];
assert builtins.attrNames reassignedOS.accountMetadata == [ "1234" ];
assert reassignedOS.users.users."1234".uid == 1234;
assert reassignedOS.users.users."1234".name == "first";
assert (hmFor reassignedOS "1234").home.uid == 1234;
assert (hmFor reassignedOS "1234").features.alpha.profileUid == 1234;
assert
  builtins.attrNames os.accountMetadata == [
    "1000"
    "1001"
  ];
assert os.accountMetadata."1000".username == "first";
assert os.accountMetadata."1000".profile.name == "profile";
assert !(os.accountMetadata."1000" ? features);
assert !(os.accountMetadata."1000".profile ? secrets);
assert os.accountMetadata."1000".secrets == { cloud.key.rekeyFile = ./test.nix; };
assert os.accountMetadata."1001".secrets == os.accountMetadata."1000".secrets;
assert noIdentity.profile.identity.keys.age == null;
assert noIdentity.profile.identity.keys.ssh == null;
assert first.facts.identity.keys.ssh == null;
assert !(first.facts.identity.keys ? age);
assert (hm "1000").home.uid == 1000;
assert (hm "1000").home.username == "first";
assert (hm "1000").features.alpha.enable;
assert (hm "1000").features.alpha.profileUid == 1000;
assert
  (hm "1000").features.alpha.inputs == [
    "argument"
    "native-argument"
    "consumer"
  ];
assert (hm "1000").features.alpha.markers == [ "hm-consumer" ];
assert reused.features.alpha.profileUid == 1001;
assert
  lib.sort builtins.lessThan (hm "1000").markers == [
    "hm-implementation"
    "profile"
    "shared"
  ];
assert !(hm "1001").features.alpha.enable;
assert
  lib.sort builtins.lessThan (hm "1001").markers == [
    "profile"
    "shared"
  ];
assert !disabled.features.alpha.enable && !disabled.workloads.service.enable;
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
assert failsDescription (first {
  users.first = profile {
    username = "first";
    homeDirectory = "relative";
  };
});
assert fails ((first.override { monitors.broken.role = "default"; }).facts.monitors);
assert fails (
  (first.override {
    wireguard = {
      endpoint = {
        address = "example.invalid";
        port = 51820;
      };
    };
  }).facts.wireguard
);
runCommand "nixos-configurations" { } "touch $out"
