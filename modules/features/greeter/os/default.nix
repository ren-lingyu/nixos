{
  config,
  pkgs,
  lib,
  llib,
  ...
}:
let
  cfg = config.self.features.greeter;
in
{
  options = {
    self.features.greeter = {
      enable = lib.mkEnableOption "greetd configuration";
      monitor = lib.mkOption {
        type = llib.types.monitor;
        readOnly = true;
        default =
          let
            defaults = lib.filter (monitor: monitor.role == "default") (
              lib.attrValues config.self.host.monitors
            );
          in
          assert lib.assertMsg (
            builtins.length defaults == 1
          ) "Greeter requires exactly one default monitor.";
          builtins.head defaults;
        description = "Default Host monitor focused by the greeter.";
      };
      sessionPackages = lib.mkOption {
        type = lib.types.listOf lib.types.package;
        readOnly = true;
        description = "Ordered executable session packages.";
      };
    };
  };

  config = lib.mkIf cfg.enable {
    self.features.greeter.sessionPackages =
      lib.optional (
        (config.self.features.niri.enable or false) && (config.self.features.niri.niri.enable or false)
      ) config.self.features.niri.sessionPackage
      ++ lib.optional (config.self.features.x11-session.enable or false
      ) config.self.features.x11-session.sessionPackage;

    assertions = [
      {
        assertion = cfg.sessionPackages != [ ];
        message = "Greeter requires at least one session provider.";
      }
      {
        assertion = builtins.all (package: (package.meta.mainProgram or "") != "") cfg.sessionPackages;
        message = "Every Greeter session package must declare a non-empty meta.mainProgram.";
      }
    ];
    users = {
      groups.greeter = { };
      users.greeter = {
        name = "greeter";
        isSystemUser = true;
        group = "greeter";
        home = "/var/users/greeter";
        extraGroups = builtins.concatLists [
          [ "input" ]
          (lib.optionals config.services.seatd.enable [ config.services.seatd.group ])
        ];
        createHome = true;
      };
    };

    environment = {
      systemPackages = cfg.sessionPackages;
      etc = {
        "greetd/environments" = {
          enable = true;
          target = "greetd/environments";
          text =
            (builtins.concatStringsSep "\n" (
              builtins.map (x_: "${builtins.baseNameOf (lib.getExe x_)}") cfg.sessionPackages
            ))
            + "\n";
        };
      };
    };

    programs.sway = {
      enable = true;
      package = pkgs.sway;
      wrapperFeatures = {
        base = true;
        gtk = true;
      };
      extraOptions = [ ];
    };

    services.greetd = {
      enable = cfg.enable;
      settings = {
        terminal = {
          vt = 1;
        };
        default_session = lib.mkForce (
          let
            concatWords_ = builtins.concatStringsSep (builtins.fromJSON "\"\\u0020\"");
            concatLines_ = builtins.concatStringsSep "\n";
            greeterOutput_ = cfg.monitor.name;
            swayGreetConfig_ =
              let
                swayGreetCommand_ = builtins.concatStringsSep ";" [
                  (concatWords_ [
                    "${lib.getExe' pkgs.coreutils "env"}"
                    "GTK_THEME=Adwaita:dark"
                    "${lib.getExe pkgs.gtkgreet}"
                    "-l"
                  ])
                  (concatWords_ [
                    "${lib.getExe' config.programs.sway.package "swaymsg"} exit"
                    ">/dev/null 2>&1 || true"
                  ])
                ];
              in
              pkgs.writeText "greetd-sway-config" (concatLines_ [
                "output * bg #000000 solid_color"
                "focus output ${greeterOutput_}"
                "focus_on_window_activation none"
                "default_border none"
                "default_floating_border none"
                "titlebar_border_thickness 0"
                "titlebar_padding 0"
                "exec \"${swayGreetCommand_}\""
              ]);
            greetdCommand_ = concatWords_ [
              "${lib.getExe' pkgs.systemd "systemd-cat"}"
              "-t"
              "greetd-sway-gtkgreet"
              "--"
              "${lib.getExe' pkgs.dbus "dbus-run-session"}"
              "--"
              "${lib.getExe' pkgs.coreutils "env"}"
              "-u"
              "DISPLAY"
              "-u"
              "WAYLAND_DISPLAY"
              "-u"
              "SWAYSOCK"
              "GTK_USE_PORTAL=0"
              "GDK_DEBUG=no-portals"
              "LIBSEAT_BACKEND=logind"
              "WLR_BACKENDS=drm,libinput"
              "XDG_SESSION_TYPE=wayland"
              "${lib.getExe config.programs.sway.package}"
              "--config"
              "${swayGreetConfig_}"
            ];
          in
          {
            user = "greeter";
            command = greetdCommand_;
          }
        );
      };
    };
  };
}
