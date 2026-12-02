{
  lib,
  runCommand,
  resources,
  llibModules,
}:
let
  alpha = resources.features.callFeature "alpha" {
    nixosModule = {
      options.features.alpha.enable = lib.mkEnableOption "alpha";
    };
    homeModule = throw "OS evaluation must not force the HM side";
  };
  beta = resources.features.callFeature "beta" {
    nixosModule = throw "HM evaluation must not force the OS side";
    homeModule = {
      options.features.beta = {
        enable = lib.mkEnableOption "beta";
        markers = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [ ];
        };
      };
    };
  };
  home = resources.users.callUser "profile" {
    homeModule = { };
    featureModules.beta = { nativeArg, ... }: { markers = [ nativeArg ]; };
  };
  homeInstance = home {
    username = "login";
    features.beta = beta { markers = [ "selected" ]; };
  };
  hm =
    (lib.evalModules {
      specialArgs.nativeArg = "profile";
      modules = [ homeInstance.homeModule ];
    }).config;
  os = (lib.evalModules { modules = [ (alpha { }).nixosModule ]; }).config;
  changed = resources.overrideScope (
    final_: prev_: {
      hosts = prev_.hosts.overrideScope (
        final_: prev_: {
          thinkbook = prev_.thinkbook.override {
            number = 42;
            users."1000" = 1234;
          };
        }
      );
    }
  );
  replaced = resources.overrideScope (
    final_: prev_: {
      inputs = {
        inherit (prev_.inputs) homeModules nixosModules nixosSystem;
        overlays = {
          inherit (prev_.inputs.overlays) share niri;
          editor = _: _: { marker = true; };
        };
      };
    }
  );
  editor =
    (lib.evalModules {
      modules = [
        { options.nixpkgs.overlays = lib.mkOption { type = lib.types.listOf lib.types.raw; }; }
        (replaced.features.editor { }).nixosModule
      ];
    }).config;
  host = changed.hosts.thinkbook { };
  invalidReservation = builtins.tryEval (
    changed.hosts.thinkbook { users."1234" = home { username = "login"; }; }
  );
  reserved = (changed.hosts.thinkbook.override { users.login = 1001; }) {
    users.login = home { username = "login"; };
  };
  fixtureScope = lib.makeScope lib.callPackageWith (final_: {
    hosts.node.facts.number = 7;
    hostTopology.hub.nodes.node = "10.100.3.${toString final_.hosts.node.facts.number}";
    inputs.nixosSystem = args: args;
    sample = llibModules.callClosure final_.callPackage final_.inputs.nixosSystem (
      { hosts, hostTopology }: {
        specialArgs.marker = "argument";
        specialArgs.number = hosts.node.facts.number;
        nixosModule.config.marker = hostTopology.hub.nodes.node;
        facts = throw "Closure must not consume intermediate Host facts";
      }
    );
  });
  overriddenFixtures = fixtureScope.overrideScope (_: _: { hosts.node.facts.number = 42; });
  fixtureClosure = overriddenFixtures.sample;
  projectedFixtures = llibModules.nixosConfigurationsOf overriddenFixtures;
  unevaluated = overriddenFixtures.overrideScope (
    _: _: { inputs.nixosSystem = throw "Closure input projection must not evaluate nixosSystem"; }
  );
in
assert os.features.alpha.enable;
assert hm.features.beta.enable;
assert
  lib.sort builtins.lessThan hm.features.beta.markers == [
    "profile"
    "selected"
  ];
assert (builtins.head editor.nixpkgs.overlays { } { }).marker;
assert changed.hostRegistry.thinkbook.number == 42;
assert host.facts.number == 42;
assert changed.hostTopology.aliyun.nodes.thinkbook == "10.100.3.42";
assert !invalidReservation.success;
assert builtins.attrNames reserved.users == [ "1001" ];
assert reserved.specialArgs.accounts."1001".username == "login";
assert lib.isFunction resources.features.editor.nixosModule;
assert
  builtins.attrNames fixtureClosure == [
    "nixosConfiguration"
    "nixosModule"
    "specialArgs"
  ];
assert
  fixtureClosure.nixosConfiguration == {
    system = null;
    modules = [ fixtureClosure.nixosModule ];
    inherit (fixtureClosure) specialArgs;
  };
assert fixtureClosure.nixosModule.config.marker == "10.100.3.42";
assert fixtureScope.sample.specialArgs.number == 7;
assert fixtureScope.sample.nixosModule.config.marker == "10.100.3.7";
assert fixtureClosure.specialArgs.number == 42;
assert fixtureClosure.specialArgs.marker == "argument";
assert builtins.attrNames projectedFixtures == [ "sample" ];
assert projectedFixtures.sample.specialArgs.number == 42;
assert builtins.attrNames (llibModules.nixosConfigurationsOf unevaluated) == [ "sample" ];
assert unevaluated.sample.specialArgs.number == 42;
assert !(builtins.tryEval unevaluated.sample.nixosConfiguration).success;
runCommand "nixos-configuration-scope" { } "touch $out"
