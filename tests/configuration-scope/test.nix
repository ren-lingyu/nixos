{
  lib,
  runCommand,
  resources,
  llibModules,
}:
let
  alpha = llibModules.callFeature "alpha" {
    nixosModule = {
      options = {
        self.features.alpha.enable = lib.mkEnableOption "alpha";
      };
    };
    homeModule = throw "OS evaluation must not force the HM side";
  };
  beta = llibModules.callFeature "beta" {
    nixosModule = throw "HM evaluation must not force the OS side";
    homeModule = {
      options = {
        self.features.beta = {
          enable = lib.mkEnableOption "beta";
          markers = lib.mkOption {
            type = lib.types.listOf lib.types.str;
            default = [ ];
          };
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
  replacedFacts = hostFixtures.overrideScope (
    _: prev_: {
      data = prev_.data // {
        hosts = prev_.data.hosts // {
          node = prev_.data.hosts.node // {
            number = 43;
          };
        };
      };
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
    data.networks.wireguard.hub.nodes.node = "10.100.3.${toString final_.hosts.node.facts.number}";
    inputs.nixosSystem = args: args;
    sample = llibModules.callClosure final_.callPackage final_.inputs.nixosSystem (
      { data }: {
        nixosModule.config.marker = data.networks.wireguard.hub.nodes.node;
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
assert os.self.features.alpha.enable;
assert hm.self.features.beta.enable;
assert
  lib.sort builtins.lessThan hm.self.features.beta.markers == [
    "profile"
    "selected"
  ];
assert map (overlay: overlay { } { }) editor.nixpkgs.overlays == [ { marker = true; } ];
assert hostFixtures.data.networks.wireguard.hub.nodes.node == "10.100.3.7";
assert changed.data.hosts.node.number == 42;
assert changed.data.networks.wireguard.hub.nodes.node == "10.100.3.42";
assert replacedFacts.data.hosts.node.number == 43;
assert replacedFacts.data.networks.wireguard.hub.nodes.node == "10.100.3.43";
assert
  builtins.attrNames fixtureClosure == [
    "nixosConfiguration"
    "nixosModule"
  ];
assert
  fixtureClosure.nixosConfiguration == {
    system = null;
    modules = [ fixtureClosure.nixosModule ];
  };
assert fixtureClosure.nixosModule.config.marker == "10.100.3.42";
assert fixtureScope.sample.nixosModule.config.marker == "10.100.3.7";
assert builtins.attrNames projectedFixtures == [ "sample" ];
assert projectedFixtures.sample.modules == [ fixtureClosure.nixosModule ];
assert unevaluated.sample.nixosModule.config.marker == "10.100.3.42";
assert builtins.attrNames (llibModules.nixosConfigurationsOf unevaluated) == [ "sample" ];
assert !(builtins.tryEval unevaluated.sample.nixosConfiguration).success;
runCommand "nixos-configuration-scope" { } "touch $out"
