{
  config,
  pkgs,
  lib,
  ...
}:
let
  cfg = config.self.features.niri;

  sessionWrapper = pkgs.writeShellScriptBin "Niri" ''
    export SYSTEMD_LOG_LEVEL=err
    exec ${lib.escapeShellArg (lib.getExe' config.programs.niri.package "niri-session")} "$@"
  '';
in
{
  options = {
    self.features.niri = {
      enable = lib.mkEnableOption "Niri system integration";
      niri.enable = lib.mkEnableOption "Niri";
      noctalia.enable = lib.mkEnableOption "Noctalia system integration" // {
        default = cfg.enable;
      };
      sessionPackage = lib.mkOption {
        type = lib.types.package;
        readOnly = true;
        default = sessionWrapper;
        description = "Executable session wrapper for login managers.";
      };
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion =
          !cfg.noctalia.enable
          || (
            config.networking.networkmanager.enable
            && config.hardware.bluetooth.enable
            && (config.services.power-profiles-daemon.enable || config.services.tuned.enable)
            && config.services.upower.enable
          );
        message = "Noctalia requires NetworkManager, Bluetooth, a power profile service and UPower.";
      }
    ];

    programs.niri = {
      enable = cfg.niri.enable;
      package = pkgs.niri-unstable;
    };

    programs.noctalia = lib.mkIf cfg.noctalia.enable {
      enable = true;
      package = pkgs.noctalia;
      recommendedServices.enable = true;
      systemd.enable = false;
    };

    environment.systemPackages = lib.mkIf cfg.niri.enable [ pkgs.xwayland-satellite ];

    services.desktopManager.gnome.enable = lib.mkForce false;
    services.gnome.gnome-keyring.enable = lib.mkForce false;
  };
}
