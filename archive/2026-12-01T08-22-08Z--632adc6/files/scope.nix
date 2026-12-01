{ lib, mkOverlays, mkWireGuardTopology }:
{
  root,
  baseModule,
  homeManager,
  nixosSystem,
  specialArgs ? { },
  overlays ? [ ],
}:
let
  resources = scope: scope.packages scope;
  callable = construct: resource: resource // { __functor = self: args: construct self args; };
  local = mkOverlays { inherit root; overlayFile = "overlay.nix"; };
  enabled = namespace: name: args: implementation: configure: {
    imports = [
      implementation
      (configure args)
      (lib.setAttrByPath [ namespace name "enable" ] true)
    ];
  };
  defaultConfig = namespace: name: args: { config = lib.setAttrByPath [ namespace name ] args; };
  selectedSide = side: feature:
    (feature.${side} or (throw "Feature ${feature.name} has no ${side} implementation")).module;
  bind = uid: user: {
    users.users.${uid} = {
      uid = lib.mkForce (builtins.fromJSON uid);
      name = lib.mkForce user.username;
      home = lib.mkForce user.homeDirectory;
      isNormalUser = lib.mkForce true;
      createHome = lib.mkForce true;
    };
    home-manager.users.${uid} = {
      imports = [ user.module ];
      home = {
        uid = lib.mkForce (builtins.fromJSON uid);
        username = lib.mkForce user.username;
        homeDirectory = lib.mkForce user.homeDirectory;
      };
    };
  };
  validateUsers = host: users:
    let
      names = map (user: user.username) (lib.attrValues users);
    in
    assert lib.assertMsg (lib.length names == lib.length (lib.unique names)) "Host ${host.name} requires unique login names";
    builtins.all (uid:
      assert lib.assertMsg (builtins.match "[1-9][0-9]*" uid != null) "Noncanonical UID: ${uid}";
      assert lib.assertMsg (builtins.fromJSON uid >= 1000) "UID below 1000: ${uid}";
      assert lib.assertMsg (builtins.elem (builtins.fromJSON uid) (lib.attrValues host.users)) "Unreserved UID: ${uid}";
      lib.assertMsg (lib.hasPrefix "/" users.${uid}.homeDirectory) "Home directory must be absolute for UID ${uid}"
    ) (builtins.attrNames users);
in
lib.makeScope lib.callPackageWith (lib.extends (lib.composeManyExtensions (lib.attrValues local ++ overlays)) (final_: {
  inherit baseModule homeManager nixosSystem;
  hostRegistry = lib.mapAttrs (_: host: host.facts) (resources final_.hosts);
  hostTopology = mkWireGuardTopology { registry = final_.hostRegistry; };

  callFeature = name: sides@{ os ? null, hm ? null }: callable
    (self: args:
      { inherit (self) name; }
      // lib.genAttrs (builtins.filter (side: builtins.hasAttr side self) [ "os" "hm" ])
        (side:
          let
            implementation = self.${side};
          in
          {
            module = enabled "features" self.name args implementation.module
              (implementation.configure or (defaultConfig "features" self.name));
          }))
    (sides // { inherit name; });

  callWorkload = name: { module, configure ? defaultConfig "workloads" name }: callable
    (self: args: {
      inherit (self) name;
      module = enabled "workloads" self.name args self.module self.configure;
    })
    { inherit name module configure; };

  callUser = name: { module ? { }, identity ? { }, secrets ? { }, featureModules ? { } }: callable
    (self: { username, homeDirectory ? "/home/${username}", features ? { } }: {
      inherit (self) name identity secrets;
      inherit username homeDirectory features;
      module.imports = [ self.module ] ++ lib.concatLists (lib.mapAttrsToList
        (featureName: feature: [ (selectedSide "hm" feature) ] ++ lib.optional
          (builtins.hasAttr featureName self.featureModules) self.featureModules.${featureName})
        features);
    })
    { inherit name module identity secrets featureModules; };

  callHost = name: { facts, module }: callable
    (self: { users ? { }, features ? { }, workloads ? { } }:
      assert validateUsers self.facts users;
      {
        inherit (self) name facts;
        inherit users features workloads;
        specialArgs = specialArgs // {
          host = self.facts;
          inherit (final_) hostRegistry hostTopology;
          accounts = lib.mapAttrs (_: user: {
            inherit (user) username homeDirectory secrets;
            profile = { inherit (user) name identity; };
          }) users;
        };
        module.imports =
          [ final_.homeManager final_.baseModule self.module { home-manager.extraSpecialArgs = specialArgs; } ]
          ++ map (selectedSide "os") (lib.attrValues features)
          ++ map (workload: workload.module) (lib.attrValues workloads)
          ++ lib.mapAttrsToList bind users;
      })
    { inherit name module; facts = facts // { inherit name; }; };
}))
