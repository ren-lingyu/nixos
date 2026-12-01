{
  lib,
  runCommand,
  resources,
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
        final_: prev_: { thinkbook = prev_.thinkbook.override { number = 42; }; }
      );
    }
  );
  replaced = resources.overrideScope (
    final_: prev_: {
      inputs = {
        inherit (prev_.inputs) homeModules nixosModules;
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
  invalidUid = builtins.tryEval (
    changed.hosts.thinkbook { users."999" = home { username = "login"; }; }
  );
  reserved = (changed.hosts.thinkbook.override { users.login = 1001; }) {
    users."1001" = home { username = "login"; };
  };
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
assert !invalidUid.success;
assert reserved.specialArgs.accounts."1001".username == "login";
assert lib.isFunction resources.features.editor.nixosModule;
runCommand "nixos-configuration-scope" { } "touch $out"
