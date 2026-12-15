{ lib, types }:
let
  secrets = import ./secrets.nix { inherit lib; };

  evalType =
    type: value:
    (lib.evalModules {
      modules = [
        {
          options = {
            value = lib.mkOption { inherit type; };
          };
          config = {
            value = value;
          };
        }
      ];
    }).config.value;

  mapModule = f: module: lib.setFunctionArgs (args: f (module args)) (lib.functionArgs module);

  callable = value: configure: value // { __functor = _: configure; };

  # A fragment is a native configuration value or a native module function
  # returning such a value. Native module arguments are preserved.
  configure =
    namespace: name: fragment:
    let
      wrap = value: { config = lib.setAttrByPath [ "self" namespace name ] value; };
    in
    if lib.isFunction fragment then mapModule wrap fragment else wrap fragment;

  enable = namespace: name: module: fragment: {
    imports = [
      module
      (configure namespace name fragment)
      (lib.setAttrByPath [ "self" namespace name "enable" ] true)
    ];
  };

  modulesOf =
    side: resources:
    lib.mapAttrsToList (
      name: resource:
      assert lib.assertMsg (resource.name == name) "Mismatched resource name `${name}`.";
      resource.${side}
    ) resources;

  uidOf =
    uid:
    assert lib.assertMsg (
      builtins.match "[1-9][0-9]*" uid != null
    ) "Account key `${uid}` must be a canonical decimal UID.";
    builtins.fromJSON uid;

  accountModule = mkAccountSecretsModule: uid: account: {
    imports = [ (mkAccountSecretsModule uid account) ];
    users.users.${uid} = {
      isNormalUser = lib.mkForce true;
      uid = lib.mkForce (uidOf uid);
      name = lib.mkForce account.username;
      createHome = lib.mkForce true;
      home = lib.mkForce account.homeDirectory;
    };
    home-manager.users.${uid} = {
      imports = [ account.homeModule ];
      home = {
        uid = lib.mkForce (uidOf uid);
        username = lib.mkForce account.username;
        homeDirectory = lib.mkForce account.homeDirectory;
      };
    };
  };
in
{
  inherit evalType mapModule secrets;
  hosts = import ./hosts { inherit lib; };

  callFeature =
    name:
    lib.makeOverridable (
      definition@{
        nixosModule ? null,
        homeModule ? null,
      }:
      let
        sides =
          lib.optionalAttrs (definition ? nixosModule) { inherit nixosModule; }
          // lib.optionalAttrs (definition ? homeModule) { inherit homeModule; };
      in
      callable ({ inherit name; } // sides) (
        fragment:
        {
          inherit name;
        }
        // lib.optionalAttrs (definition ? nixosModule) {
          nixosModule = enable "features" name nixosModule fragment;
        }
        // lib.optionalAttrs (definition ? homeModule) {
          homeModule = enable "features" name homeModule fragment;
        }
      )
    );

  callWorkload =
    name:
    lib.makeOverridable (
      { nixosModule }:
      callable { inherit name nixosModule; } (fragment: {
        inherit name;
        nixosModule = enable "workloads" name nixosModule fragment;
      })
    );

  callUser =
    name:
    lib.makeOverridable (
      {
        identity ? { },
        secrets ? { },
        homeModule,
        featureModules ? { },
      }:
      let
        facts = evalType types.user { inherit name identity secrets; };
        profile = { inherit (facts) name identity; };
        declarations = facts.secrets;
      in
      callable
        {
          inherit name profile;
          secrets = declarations;
        }
        (
          {
            username,
            homeDirectory ? "/home/${username}",
            features ? { },
          }:
          assert lib.assertMsg (lib.types.nonEmptyStr.check username)
            "Account username must be a nonempty string.";
          assert lib.assertMsg (builtins.isString homeDirectory) "Account home must be a string.";
          assert lib.assertMsg (lib.hasPrefix "/" homeDirectory) "Account home must be absolute.";
          {
            inherit username homeDirectory profile;
            secrets = declarations;
            homeModule.imports = [
              homeModule
            ]
            ++ modulesOf "homeModule" features
            ++ lib.mapAttrsToList (feature: fragment: configure "features" feature fragment) (
              lib.intersectAttrs features featureModules
            );
          }
        )
    );

  callHost =
    { base, mkHostNetworkModule }:
    name:
    lib.makeOverridable (
      {
        number,
        users ? { },
        monitors ? { },
        publicIpAddress ? null,
        wireguard ? null,
        identity ? { },
        nixosModule,
      }:
      let
        facts = evalType types.host {
          inherit
            name
            number
            users
            monitors
            identity
            publicIpAddress
            wireguard
            ;
        };
      in
      callable { inherit name facts nixosModule; } (
        {
          features ? { },
          workloads ? { },
          users ? { },
        }:
        let
          bindings = lib.mapAttrsToList (
            hostUserName: account:
            assert lib.assertMsg (builtins.hasAttr hostUserName facts.users)
              "Host `${name}` has no user registry entry `${hostUserName}`.";
            let
              uid = facts.users.${hostUserName};
            in
            assert lib.assertMsg (
              uid >= 1000
            ) "Host `${name}` User binding `${hostUserName}` requires a UID of at least 1000.";
            lib.nameValuePair (toString uid) account
          ) users;
          accounts = builtins.listToAttrs bindings;
          names = map (account: account.username) (lib.attrValues accounts);
        in
        assert lib.assertMsg (
          lib.length names == lib.length (lib.unique names)
        ) "Account login names must be unique.";
        assert builtins.all (account: builtins.deepSeq account.secrets true) (lib.attrValues accounts);
        {
          inherit
            name
            facts
            features
            workloads
            ;
          users = accounts;
          nixosModule = {
            self.host = facts;
            imports = [
              (mkHostNetworkModule facts)
              base.nixosModule
              nixosModule
              { home-manager.sharedModules = lib.mkAfter [ base.homeModule ]; }
              ({ config, ... }: {
                self.users = lib.mapAttrs (
                  hostUserName: account:
                  let
                    uid = facts.users.${hostUserName};
                  in
                  {
                    inherit uid;
                    inherit (account) username homeDirectory;
                  }
                  // config.home-manager.users.${toString uid}.self
                ) users;
              })
            ]
            ++ modulesOf "nixosModule" features
            ++ modulesOf "nixosModule" workloads
            ++ lib.mapAttrsToList (accountModule base.mkAccountSecretsModule) accounts;
          };
        }
      )
    );

  callClosure =
    callPackage: nixosSystem: closure:
    let
      host = callPackage closure { };
    in
    {
      inherit (host) nixosModule;
      nixosConfiguration = nixosSystem {
        system = null;
        modules = [ host.nixosModule ];
      };
    };

  nixosConfigurationsOf =
    closures:
    lib.mapAttrs (_: closure: closure.nixosConfiguration) (
      lib.filterAttrs (_: value: builtins.isAttrs value && value ? nixosConfiguration) closures
    );
}
