{
  pkgs,
  config,
  lib,
  ...
}:
{
  options.self.features.x11-session.enable =
    lib.mkEnableOption "Home Manager X11 session integration";

  config = lib.mkIf config.self.features.x11-session.enable {
    programs.rofi = {
      enable = true;
      package = pkgs.rofi;
    };
  };
}
