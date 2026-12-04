{ lib }:
let
  secrets = import ./secrets.nix { inherit lib; };
  inherit (secrets) validateTree;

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

  identityKey =
    ssh: value:
    if value == null then
      null
    else
      assert lib.assertMsg (
        !ssh || lib.types.nonEmptyStr.check (value.type or null)
      ) "SSH identity type must be a nonempty string.";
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
  inherit mapModule secrets;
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
          assert lib.assertMsg (lib.types.nonEmptyStr.check username)
            "Account username must be a nonempty string.";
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
        wg =
          if wireguard == null then
            null
          else
            {
              listenPort = null;
              endpoint = null;
            }
            // wireguard;
        facts =
          assert lib.assertMsg (
            builtins.isAttrs users && lib.all lib.types.ints.unsigned.check (lib.attrValues users)
          ) "Host `${name}` users must contain nonnegative integer UID reservations.";
          assert lib.assertMsg (
            publicIpAddress == null || builtins.isString publicIpAddress
          ) "Host `${name}` publicIpAddress must be null or a string.";
          assert lib.assertMsg (
            wireguard == null || builtins.isAttrs wireguard
          ) "Host `${name}` wireguard must be null or an attribute set.";
          assert lib.assertMsg (
            wg == null || lib.types.nonEmptyStr.check (wg.publicKey or null)
          ) "Host `${name}` wireguard.publicKey must be a nonempty string.";
          assert lib.assertMsg (
            wg == null
            || builtins.isPath (wg.privateKey or null)
            || lib.types.nonEmptyStr.check (wg.privateKey or null)
          ) "Host `${name}` wireguard.privateKey must be a path or nonempty string.";
          assert lib.assertMsg (
            wg == null || wg.listenPort == null || lib.types.port.check wg.listenPort
          ) "Host `${name}` wireguard.listenPort must be null or a port.";
          assert lib.assertMsg (
            wg == null
            || wg.endpoint == null
            || (builtins.isAttrs wg.endpoint && lib.types.nonEmptyStr.check (wg.endpoint.address or null))
          ) "Host `${name}` wireguard.endpoint must provide a nonempty address.";
          assert lib.assertMsg (
            wg == null || wg.endpoint == null || lib.types.port.check (wg.endpoint.port or null)
          ) "Host `${name}` wireguard.endpoint.port must be a port.";
          assert lib.assertMsg (
            wg == null || wg.endpoint == null || wg.listenPort != null
          ) "Host `${name}` with a WireGuard endpoint must provide wireguard.listenPort.";
          {
            inherit name users publicIpAddress;
            number =
              assert lib.assertMsg (builtins.isInt number && number > 0) "Invalid Host number.";
              number;
            monitors = hostMonitors name monitors;
            identity = hostIdentity identity;
            wireguard = wg;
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
            accountName: account:
            assert lib.assertMsg (builtins.hasAttr accountName facts.users)
              "Host `${name}` has no UID reservation `${accountName}`.";
            let
              uid = facts.users.${accountName};
            in
            assert lib.assertMsg (
              uid >= 1000
            ) "Host `${name}` UID reservation `${accountName}` must be an integer of at least 1000.";
            lib.nameValuePair (toString uid) account
          ) users;
          uidKeys = map (binding: binding.name) bindings;
          accounts = builtins.listToAttrs bindings;
          names = map (account: account.username) (lib.attrValues accounts);
        in
        assert lib.assertMsg (
          lib.length uidKeys == lib.length (lib.unique uidKeys)
        ) "Host `${name}` selected Account UIDs must be unique.";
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
            self.host = {
              inherit (facts) users identity;
              monitors = lib.mkOptionDefault facts.monitors;
            };
            imports = [
              (mkHostNetworkModule facts)
              base.nixosModule
              nixosModule
              { home-manager.sharedModules = lib.mkAfter [ base.homeModule ]; }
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
