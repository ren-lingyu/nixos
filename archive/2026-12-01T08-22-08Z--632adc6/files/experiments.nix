{ nixpkgs, project, loader, scopeFile ? ./scope.nix, caseName }:
let
  lib = import (nixpkgs + "/lib");
  projectLib = import (project + "/lib") { inherit lib; };
  inherit (lib) mkOption types;
  mk = type: mkOption { inherit type; };
  raw = mk types.raw;
  str = mk types.str;
  on = lib.mkEnableOption;
  deferredMap = mkOption { type = types.attrsOf types.deferredModule; default = { }; };
  desktopOptions = {
    enable = on "desktop";
    value = str;
    monitor = str;
  };
  baseModule = { config, ... }: {
    imports = [ (project + "/modules/base/os/secrets.nix") ];
    options = {
      age.secrets = mk (types.attrsOf (types.submodule ({ name, ... }: {
        options = {
          rekeyFile = mk types.path;
          owner = str;
          group = str;
          mode = str;
          path = mkOption { type = types.str; default = "/run/agenix/${name}"; };
        };
      })));
      features.desktop = desktopOptions;
      observedHost = str;
      workloads.demo = { enable = on "demo"; endpoint = str; };
      users.users = mk (types.attrsOf (types.submodule {
        options = {
          uid = mk types.int;
          name = str;
          home = str;
          createHome = mk types.bool;
          isNormalUser = mk types.bool;
        };
      }));
    };
  };
  homeManager.options.home-manager = {
    users = deferredMap;
    extraSpecialArgs = raw;
  };
  makeScope = import scopeFile {
    inherit lib;
    inherit (import loader { inherit lib; }) mkOverlays;
    inherit (projectLib.hosts) mkWireGuardTopology;
  };
  external = final_: prev_: {
    label = "external";
    hosts = prev_.hosts.overrideScope (_: previous: {
      alpha = previous.alpha // { facts = previous.alpha.facts // { label = "updated"; }; };
    });
  };
  make = overlays: makeScope {
    root = ./fixtures;
    inherit overlays baseModule homeManager;
    nixosSystem = { modules, specialArgs, system }:
      assert system == null;
      (lib.evalModules { inherit modules specialArgs; }).config;
    specialArgs = { llib = projectLib; marker = 42; };
  };
  scope = make [ (_: _: { label = "local"; }) external ];
  user = scope.users.alice;
  desktop = scope.features.desktop;
  h = scope.hosts.alpha;
  args = {
    features.desktop = desktop { osValue = "os"; };
    users."1000" = user {
      username = "example";
      features = {
        desktop = desktop { hmValue = "hm"; };
        agent = scope.features.agent { };
      };
    };
    users."1001" = user { username = "another"; };
    workloads.demo = scope.workloads.demo { endpoint = scope.hostTopology.alpha.nodes.beta; };
  };
  host = h args;
  os = scope.nixosSystem { modules = [ host.module ]; inherit (host) specialArgs; system = null; };
  hm = uid: (lib.evalModules {
    specialArgs = os.home-manager.extraSpecialArgs // { osConfig = os; };
    modules = [
      { options = {
          features.desktop = desktopOptions;
          features.agent = { enable = on "agent"; provider = str; };
          home = { uid = mk types.int; username = str; homeDirectory = str; };
          secrets.demo.path = mkOption { type = types.str; readOnly = true; };
        };
      }
      os.home-manager.users.${uid}
    ];
  }).config;
  callable = { value }: {
    inherit value;
    __functor = self: { delta ? 1 }: self.value + delta;
  };
  native = scope.callFeature "native" { os.module = {
    options.features.native = { enable = on "native"; items = mk (types.listOf types.str); value = str; };
    config.features.native = {
      items = lib.mkBefore [ "before" ];
      value = lib.mkDefault "default";
    };
  }; };
  nativeValue = value: (lib.evalModules {
    modules = [
      (native value).os.module
      { features.native.items = [ "plain" ]; }
    ];
  }).config.features.native;
  cases = {
    A_callable = {
      ordinary = builtins.isFunction { };
      function = builtins.functionArgs callable;
      callableBuiltin = builtins.isFunction (callable { value = 1; });
      callableLib = lib.isFunction (callable { value = 1; });
      callableArgs = lib.functionArgs (callable { value = 1; });
      automatic = lib.callPackageWith { value = 2; } callable { } { };
      explicit = lib.callPackageWith { value = 2; } callable { value = 3; } { delta = 4; };
      override = (lib.makeOverridable callable { value = 2; }).override { value = 6; } { };
      distinctInstances = [ (user { username = "one"; }).homeDirectory (user { username = "two"; }).homeDirectory ];
    };
    A_builtinArgs = builtins.functionArgs (callable { value = 1; });
    A_missing = lib.callPackageWith { } callable { };
    B_overlays = {
      inherit (os) observedHost;
      userSeesOverride = user.identity.label;
      names = builtins.attrNames host.specialArgs.hostRegistry;
      manager = scope.hosts ? overrideScope;
      injected = (scope.hosts.callPackage ({ label }: label) { });
      direct = scope.hosts ? label;
    };
    C_native = nativeValue (lib.mkMerge [
      (lib.mkIf false { value = throw "disabled content"; })
      { value = lib.mkForce "chosen"; items = lib.mkAfter [ "after" ]; }
    ]);
    C_unknown = nativeValue { unknown = true; };
    C_type = (nativeValue { value = 42; }).value;
    C_false = (nativeValue { enable = false; }).enable;
    C_forceFalse = (nativeValue { enable = lib.mkForce false; }).enable;
    C_missingSide = builtins.attrNames (builtins.elemAt (h { features.agent = scope.features.agent { }; }).module.imports 4);
    C_lazySide = builtins.length (((scope.callFeature "lazy" { os.module = { }; hm = throw "unused HM"; }) { }).os.module.imports);
    C_dependency = (lib.evalModules {
      modules = [ ((scope.callFeature "dependent" {
        os.module = { config, ... }: {
          options = { features.dependent.enable = on "dependent"; assertions = raw; };
          config.assertions = [{ assertion = config.features.peer.enable or false; message = "peer required"; }];
        };
      }) { }).os.module ];
    }).config.assertions;
    C_unselected = builtins.attrNames (h { }).features;
    C_resourceIsNotModule = (lib.evalModules { modules = [ (callable { value = 1; }) ]; }).config;
    D_bind = {
      inherit (os) users;
      first = (hm "1000").home;
      second = (hm "1001").home;
      provider = (hm "1000").features.agent.provider;
      secret = os.age.secrets."secrets.user.1000.demo".mode;
      isolated = !(hm "1001").features.agent.enable;
      monitors = [ os.features.desktop.monitor (hm "1000").features.desktop.monitor ];
      values = [ os.features.desktop.value (hm "1000").features.desktop.value ];
      beta = (scope.hosts.beta { users."1000" = user { username = "backup"; }; }).users."1000".username;
      marker = os.home-manager.extraSpecialArgs.marker;
      osIdentity = host.specialArgs.accounts."1000".profile.identity.label;
      noScopeLeak = !(host.specialArgs ? hosts || host.specialArgs ? callHost);
    };
    D_noncanonical = (h { users."01000" = user { username = "example"; }; }).name;
    D_low = (h { users."999" = user { username = "example"; }; }).name;
    D_unreserved = (h { users."1099" = user { username = "example"; }; }).name;
    D_duplicate = (h { users = { "1000" = user { username = "example"; }; "1001" = user { username = "example"; }; }; }).name;
    D_relative = (h { users."1000" = user { username = "example"; homeDirectory = "relative"; }; }).name;
    E_topology = {
      actual = os.workloads.demo.endpoint;
      changed = (make [
        (_: _: { label = "local"; })
        (_: prev_: { hosts = prev_.hosts.overrideScope (_: previous: {
          beta = previous.beta // { facts = previous.beta.facts // { number = 8; }; };
        }); })
      ]).hostTopology.alpha.nodes.beta;
      numbers = lib.mapAttrs (_: item: item.number) scope.hostRegistry;
    };
  };
in cases.${caseName}
