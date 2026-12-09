{
  config,
  pkgs,
  lib,
  ...
}:
let
  cfg = config.self.features.agent;
  user = cfg.openclaw.user;
  usrCfg = user.features.agent;

  providers = cfg.openclaw.providers;
  credentialName = name: "${name}-api-key";
in
{
  options = {
    self.features.agent = {
      enable = lib.mkEnableOption "system agent tools";

      openclaw = {
        enable = lib.mkEnableOption "OpenClaw gateway";

        user = lib.mkOption {
          type = lib.types.nullOr lib.types.raw;
          default = null;
          description = "Optional bound User configuration consumed by the OpenClaw gateway.";
        };

        providers = lib.mkOption {
          type = lib.types.raw;
          internal = true;
          readOnly = true;
          default =
            if user == null then
              { }
            else
              lib.filterAttrs (_: provider: provider.enable) usrCfg.openclaw.providers;
        };
      };
    };
  };

  config = lib.mkIf cfg.enable {
    environment.pathsToLink = [ "/share/skills" ];

    services.openclaw-gateway =
      let
        withUser = lib.mkIf (user != null);
      in
      {
        enable = cfg.openclaw.enable;
        package = pkgs.openclaw-gateway;

        createUser = user == null;
        user = withUser user.username;
        # Temporary dependency on the UID-based native user attribute name.
        group = withUser config.users.users.${toString user.uid}.group;
        stateDir = withUser "${user.homeDirectory}/.openclaw";

        environment = {
          OPENCLAW_NIX_MODE = "1";
          OPENCLAW_DISABLE_PERSISTED_PLUGIN_REGISTRY = lib.mkIf (providers != { }) "1";
        };

        config = {
          gateway = {
            mode = "local";
            bind = "loopback";
          };

          browser.enabled = false;

          tools.web = {
            search.enabled = true;
            fetch.enabled = true;
          };

          plugins = {
            load.paths = lib.mapAttrsToList (name: _: toString pkgs.openclawRuntimePlugins.${name}) providers;

            entries = lib.mapAttrs (_: _: { enabled = true; }) providers;
          };

          secrets.providers = lib.mapAttrs' (
            name: _:
            lib.nameValuePair (credentialName name) {
              source = "file";
              mode = "singleValue";
              path = "\${CREDENTIALS_DIRECTORY}/${credentialName name}";
            }
          ) providers;

          models.providers = lib.mapAttrs (name: _: {
            auth = "api-key";
            apiKey = {
              source = "file";
              provider = credentialName name;
              id = "value";
            };
          }) providers;
        };
      };

    systemd.services =
      let
        gateway = config.services.openclaw-gateway;
      in
      lib.mkIf cfg.openclaw.enable {
        "${gateway.unitName}" = {
          after = lib.optional (providers != { }) "agenix-install-secrets.service";

          serviceConfig = {
            # Secret delivery.
            LoadCredential = lib.mapAttrsToList (
              name: provider: "${credentialName name}:${provider.apiKeyFile}"
            ) providers;

            # Privilege isolation.
            NoNewPrivileges = true;
            CapabilityBoundingSet = "";
            AmbientCapabilities = "";
            RestrictSUIDSGID = true;

            # Filesystem isolation.
            ProtectSystem = "strict";
            ProtectHome = true;
            PrivateTmp = true;
            ReadWritePaths = [ gateway.stateDir ];
            UMask = "0077";

            # Host management interfaces and original secret files.
            InaccessiblePaths = [
              "-/etc/mihomo"
              "-/nix/var/nix/daemon-socket"
              "-/nix/var/nix/gc-roots-socket"
              "-${config.age.secretsDir}"
              "-${config.age.secretsMountPoint}"
            ];

            # Kernel and device protection.
            PrivateDevices = true;
            ProtectKernelTunables = true;
            ProtectKernelModules = true;
            ProtectKernelLogs = true;
            ProtectClock = true;
            ProtectProc = "invisible";

            # Internal resource management.
            Delegate = true;
            DelegateSubgroup = "gateway";
          };
        };
      };
  };
}
