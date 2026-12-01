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
  closureScope = changed.overrideScope (
    final_: prev_: {
      inputs = {
        inherit (prev_.inputs) overlays nixosModules homeModules;
        nixosSystem = args: args;
      };
    }
  );
  nixosConfigurations = llibModules.nixosConfigurationsOf closureScope.closures;
  closures = lib.getAttrs (builtins.attrNames nixosConfigurations) closureScope.closures;
  fixtureClosure = closureScope.closures.callClosure (
    { hosts, hostTopology }: {
      specialArgs.marker = "argument";
      specialArgs.number = hosts.thinkbook.facts.number;
      nixosModule.config.marker = hostTopology.aliyun.nodes.thinkbook;
      facts = throw "Closure must not consume intermediate Host facts";
    }
  );
  unevaluated = closureScope.closures.overrideScope (
    final_: prev_: {
      inputs.nixosSystem = throw "Closure input projection must not evaluate nixosSystem";
    }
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
  builtins.attrNames nixosConfigurations == [
    "nixos"
    "nixos-matebook"
    "nixos-server"
    "nixos-wsl"
  ];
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
assert fixtureClosure.specialArgs.number == 42;
assert builtins.all (closure: builtins.attrNames closure == builtins.attrNames fixtureClosure) (
  lib.attrValues closures
);
assert fixtureClosure.specialArgs.marker == "argument";
assert closures.nixos.specialArgs.host.number == 42;
assert closures.nixos.specialArgs.host.users."1000" == 1234;
assert builtins.attrNames closures.nixos.specialArgs.accounts == [ "1234" ];
assert closures.nixos.specialArgs.accounts."1234".username == "lingyu";
assert nixosConfigurations.nixos.specialArgs.host.number == 42;
assert nixosConfigurations.nixos.specialArgs.hostRegistry.thinkbook.number == 42;
assert nixosConfigurations.nixos.specialArgs.hostTopology.aliyun.nodes.thinkbook == "10.100.3.42";
assert nixosConfigurations.nixos-server.specialArgs.host.name == "aliyun";
assert unevaluated.nixos.specialArgs.host.number == 42;
assert !(builtins.tryEval unevaluated.nixos.nixosConfiguration).success;
runCommand "nixos-configuration-scope" { } "touch $out"
