{
  pkgs,
  lib,
  config,
  ...
}:
{
  options.self.features.x11-session = {
    enable = lib.mkEnableOption "system X11 session integration";
  };

  config = lib.mkIf config.self.features.x11-session.enable {
    services.xserver = {
      enable = true;

      displayManager.startx = {
        enable = true;
        generateScript = true;
      };

      windowManager.icewm = {
        enable = true;
      };
    };

    environment.systemPackages = with pkgs; [
      xdg-utils
      xrandr
    ];
  };
}
