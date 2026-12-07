{
  lib,
  runCommand,
  mapModule,
  callFeature,
}:
let
  fragment = { input, ... }: { value = input; };
  mapped = mapModule (value: { config.result = value.value; }) fragment;
  evaluated = lib.evalModules {
    modules = [
      {
        options = {
          result = lib.mkOption { type = lib.types.int; };
        };
        config = {
          _module.args.input = 42;
        };
      }
      mapped
    ];
  };

  # Synthetic native modules: the constructor must preserve their own semantics,
  # including contributions outside the feature namespace when disabled.
  mkModule = side: {
    options = {
      self.features.sample = {
        enable = lib.mkEnableOption "sample";
        values = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [ ];
        };
      };
      marker = lib.mkOption { type = lib.types.str; };
    };
    config = {
      self.features.sample.values = [ side ];
      marker = side;
    };
  };
  osModule = mkModule "os";
  hmModule = mkModule "hm";
  osOnly = callFeature "sample" { nixosModule = osModule; };
  hmOnly = callFeature "sample" { homeModule = hmModule; };
  both = callFeature "sample" {
    nixosModule = osModule;
    homeModule = hmModule;
  };
  staticFragment = {
    values = lib.mkAfter [ "static" ];
  };
  functionFragment =
    {
      nativeInput,
      config,
      lib,
      ...
    }:
    {
      values = lib.mkAfter [
        nativeInput
        (if config.self.features.sample.enable then "enabled" else "disabled")
      ];
    };
  evaluate =
    module:
    (lib.evalModules {
      modules = [
        { _module.args.nativeInput = "argument"; }
        module
      ];
    }).config;
  check =
    module: side: enabled: extra:
    let
      config = evaluate module;
    in
    config.marker == side
    &&
      config.self.features.sample == {
        enable = enabled;
        values = [ side ] ++ extra;
      };
  osLazy = both.override { homeModule = throw "OS must not force HM"; };
  hmLazy = both.override { nixosModule = throw "HM must not force OS"; };
  overridden = both.override { nixosModule = mkModule "overridden"; };
in
assert lib.functionArgs mapped == lib.functionArgs fragment;
assert (mapped { input = 42; }) == { config.result = 42; };
assert evaluated.config.result == 42;
assert
  (mapModule (value: { payload = value; }) fragment { input = 42; }) == { payload.value = 42; };
assert osOnly.name == "sample";
assert hmOnly.name == "sample";
assert both.name == "sample";
assert (both { }).name == "sample";
assert !(osOnly ? homeModule) && !((osOnly { }) ? homeModule);
assert !(hmOnly ? nixosModule) && !((hmOnly { }) ? nixosModule);
assert osOnly ? nixosModule;
assert hmOnly ? homeModule;
assert check osOnly.nixosModule "os" false [ ];
assert check hmOnly.homeModule "hm" false [ ];
assert check (osOnly { }).nixosModule "os" true [ ];
assert check (hmOnly { }).homeModule "hm" true [ ];
assert check both.nixosModule "os" false [ ];
assert check both.homeModule "hm" false [ ];
assert check (both staticFragment).nixosModule "os" true [ "static" ];
assert check (both staticFragment).homeModule "hm" true [ "static" ];
assert check (both functionFragment).nixosModule "os" true [
  "argument"
  "enabled"
];
assert check (both functionFragment).homeModule "hm" true [
  "argument"
  "enabled"
];
assert check osLazy.nixosModule "os" false [ ];
assert check (osLazy staticFragment).nixosModule "os" true [ "static" ];
assert check hmLazy.homeModule "hm" false [ ];
assert check (hmLazy staticFragment).homeModule "hm" true [ "static" ];
assert check overridden.nixosModule "overridden" false [ ];
assert check (overridden staticFragment).nixosModule "overridden" true [ "static" ];
assert check overridden.homeModule "hm" false [ ];
runCommand "nixos-lib-modules" { } "touch $out"
