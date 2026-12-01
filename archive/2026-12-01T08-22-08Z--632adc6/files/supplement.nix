{ nixpkgs, project, loader, caseName }:
let
  lib = import (nixpkgs + "/lib");
  inherit (import loader { inherit lib; }) mkOverlays;
  hostsLib = import (project + "/lib/hosts.nix") { inherit lib; };
  make = import ./scope.nix { inherit lib mkOverlays; inherit (hostsLib) mkWireGuardTopology; };
  collision = _: prev: {
    hosts = prev.hosts.overrideScope (_: before: {
      beta = before.beta // { facts = before.beta.facts // { number = 1; }; };
    });
  };
  makeFixture = extra: make {
    root = ./fixtures;
    baseModule = { options.baseSeen = lib.mkOption { type = lib.types.str; }; config.baseSeen = "base"; };
    homeManager.options.home-manager.extraSpecialArgs = lib.mkOption { type = lib.types.raw; };
    nixosSystem = throw "global facts must not invoke nixosSystem";
    overlays = [ (_: _: { label = "fixture"; }) ] ++ extra;
  };
  scope = makeFixture [ ];
  numbers = s: map (item: item.number) (lib.attrValues s.hostRegistry);
  check = s:
    let values = numbers s;
    in assert lib.assertMsg (lib.length values == lib.length (lib.unique values)) "Duplicate Host number"; values;
  graphical = scope.hosts.alpha;
  headless = graphical // { facts = graphical.facts // { monitors = { }; }; };
  greeter = scope.callFeature "greeter" {
    os.module = { host, ... }: {
      options.features.greeter = {
        enable = lib.mkEnableOption "greeter";
        monitor = lib.mkOption { type = lib.types.str; };
      };
      config.features.greeter.monitor =
        let defaults = builtins.filter (m: m.role == "default") (lib.attrValues host.monitors);
        in assert lib.assertMsg (lib.length defaults == 1) "Greeter requires exactly one default monitor";
        (builtins.head defaults).role;
    };
  };
  evaluate = resource: features:
    let host = resource { inherit features; };
    in (lib.evalModules {
      inherit (host) specialArgs;
      modules = [
        host.module
        { options.observedHost = lib.mkOption { type = lib.types.str; }; }
      ];
    }).config;
in {
  E_unique = check scope;
  E_collision = check (makeFixture [ collision ]);
  D_greeter = (evaluate graphical { greeter = greeter { }; }).features.greeter.monitor;
  D_headless = (evaluate headless { }).baseSeen;
  D_greeterMissingMonitor = (evaluate headless { greeter = greeter { }; }).features.greeter.monitor;
}.${caseName}
