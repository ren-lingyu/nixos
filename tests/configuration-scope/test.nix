{
  lib,
  runCommand,
  resources,
  llibModules,
}:
let
  alpha = llibModules.callFeature "alpha" {
    nixosModule = {
      options.features.alpha.enable = lib.mkEnableOption "alpha";
    };
    homeModule = throw "OS evaluation must not force the HM side";
  };
  beta = llibModules.callFeature "beta" {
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
  home = llibModules.callUser "profile" {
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
  hostFixtures = resources.overrideScope (
    final_: _: {
      hosts = lib.makeScope final_.newScope (_: {
        node.facts = {
          number = 7;
          wireguard = {
            endpoint = null;
            listenPort = null;
            publicKey = "fixture-node-key";
          };
        };
        hub.facts = {
          number = 3;
          wireguard = {
            endpoint = {
              address = "192.0.2.3";
              port = 51820;
            };
            listenPort = 51820;
            publicKey = "fixture-hub-key";
          };
        };
      });
    }
  );
  changed = hostFixtures.overrideScope (
    _: prev_: {
      hosts = prev_.hosts.overrideScope (
        _: prevHosts: {
          node.facts = prevHosts.node.facts // {
            number = 42;
          };
        }
      );
    }
  );
  replaced = resources.overrideScope (_: _: { inputs.overlays.editor = _: _: { marker = true; }; });
  editor =
    (lib.evalModules {
      modules = [
        { options.nixpkgs.overlays = lib.mkOption { type = lib.types.listOf lib.types.raw; }; }
        (replaced.features.editor { }).nixosModule
      ];
    }).config;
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
assert map (overlay: overlay { } { }) editor.nixpkgs.overlays == [ { marker = true; } ];
assert hostFixtures.hostTopology.hub.nodes.node == "10.100.3.7";
assert changed.hostRegistry.node.number == 42;
assert changed.hostTopology.hub.nodes.node == "10.100.3.42";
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
