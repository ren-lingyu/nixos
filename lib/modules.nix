{ lib, validateTree }:
let
  mapModule = f: module: lib.setFunctionArgs (args: f (module args)) (lib.functionArgs module);

  callable = value: configure: value // { __functor = _: configure; };

  # A fragment is a native configuration value or a native module function
  # returning such a value. Native module arguments are preserved.
  configure =
    namespace: name: fragment:
    let
      wrap = value: { config = lib.setAttrByPath [ namespace name ] value; };
    in
    if lib.isFunction fragment then mapModule wrap fragment else wrap fragment;

  enable = namespace: name: module: fragment: {
    imports = [
      module
      (configure namespace name fragment)
      (lib.setAttrByPath [ namespace name "enable" ] true)
    ];
  };

  modulesOf =
    side: resources:
    lib.mapAttrsToList (
      name: resource:
      assert lib.assertMsg (resource.name == name) "Mismatched resource name `${name}`.";
      resource.${side}
    ) resources;

  identityKey =
    ssh: value:
    if value == null then
      null
    else
      lib.recursiveUpdate {
        public = {
          key = null;
          path = null;
        }
        // lib.optionalAttrs ssh { ageRecipient = null; };
        private = {
          key = null;
          path = null;
        };
      } value;

  hostIdentity = identity: {
    rootAccess = identity.rootAccess or false;
    keys.ssh = identityKey true (identity.keys.ssh or null);
  };

  userIdentity = identity: {
    keys = {
      age = identityKey false (identity.keys.age or null);
      ssh = identityKey true (identity.keys.ssh or null);
    };
  };

  hostMonitors =
    name: monitors:
    let
      normalized = lib.mapAttrs (
        key: monitor:
        {
          name = key;
          role = null;
          mode = null;
          scale = null;
        }
        // monitor
        // {
          mode = if (monitor.mode or null) == null then null else { refresh = null; } // monitor.mode;
        }
      ) monitors;
      values = lib.attrValues normalized;
      names = map (monitor: monitor.name) values;
    in
    assert lib.assertMsg (
      lib.count (monitor: monitor.role == "default") values <= 1
    ) "At most one monitor in Host `${name}` may have role = default.";
    assert lib.assertMsg (
      lib.length names == lib.length (lib.unique names)
    ) "Monitor names in Host `${name}` must be unique.";
    assert lib.assertMsg (builtins.all (
      monitor: monitor.role != "default" || monitor.mode != null
    ) values) "Default monitors in Host `${name}` must provide a mode.";
    normalized;

  uidOf =
    uid:
    assert lib.assertMsg (
      builtins.match "[1-9][0-9]*" uid != null
    ) "Account key `${uid}` must be a canonical decimal UID.";
    builtins.fromJSON uid;

  accountModule = uid: account: {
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
  inherit mapModule;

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
        profile = {
          inherit name;
          identity = userIdentity identity;
        };
        declarations = validateTree secrets;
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
    {
      base,
      hostRegistry,
      hostTopology,
      specialArgs,
    }:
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
        facts = {
          inherit name users publicIpAddress;
          number =
            assert lib.assertMsg (builtins.isInt number && number > 0) "Invalid Host number.";
            number;
          monitors = hostMonitors name monitors;
          identity = hostIdentity identity;
          wireguard =
            if wireguard == null then
              null
            else
              let
                wg = {
                  listenPort = null;
                  endpoint = null;
                }
                // wireguard;
              in
              assert lib.assertMsg (
                wg.endpoint == null || wg.listenPort != null
              ) "Host `${name}` with a WireGuard endpoint must provide wireguard.listenPort.";
              wg;
        };
      in
      callable { inherit name facts nixosModule; } (
        {
          features ? { },
          workloads ? { },
          users ? { },
        }:
        let
          names = map (account: account.username) (lib.attrValues users);
          validAccount =
            uid: account:
            assert lib.assertMsg (
              uidOf uid >= 1000 && lib.elem (uidOf uid) (lib.attrValues facts.users)
            ) "Host `${name}` account UID `${uid}` is not reserved or is below 1000.";
            assert lib.assertMsg (lib.hasPrefix "/" account.homeDirectory) "Account home must be absolute.";
            builtins.deepSeq account.secrets true;
        in
        assert lib.assertMsg (
          lib.length names == lib.length (lib.unique names)
        ) "Account login names must be unique.";
        assert builtins.all (value: value) (lib.mapAttrsToList validAccount users);
        {
          inherit
            name
            facts
            features
            workloads
            users
            ;
          specialArgs = specialArgs // {
            host = facts;
            inherit hostRegistry hostTopology;
            accounts = lib.mapAttrs (_: account: {
              inherit (account)
                username
                homeDirectory
                profile
                secrets
                ;
            }) users;
          };
          nixosModule = {
            imports = [
              base.nixosModule
              nixosModule
              {
                home-manager.extraSpecialArgs = specialArgs;
                home-manager.sharedModules = lib.mkAfter [ base.homeModule ];
              }
            ]
            ++ modulesOf "nixosModule" features
            ++ modulesOf "nixosModule" workloads
            ++ lib.mapAttrsToList accountModule users;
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
      inherit (host) specialArgs nixosModule;
      nixosConfiguration = nixosSystem {
        system = null;
        modules = [ host.nixosModule ];
        inherit (host) specialArgs;
      };
    };

  nixosConfigurationsOf =
    closures:
    lib.mapAttrs (_: closure: closure.nixosConfiguration) (
      lib.filterAttrs (_: value: builtins.isAttrs value && value ? nixosConfiguration) closures
    );
}
