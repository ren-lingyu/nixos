{
  config,
  pkgs,
  lib,
  ...
}:
let
  cfg = config.self.features.niri;
in
{
  config = lib.mkIf (cfg.enable && cfg.niri.enable) {
    programs.niri.settings.animations = {
      enable = false;
      slowdown = null;
    };
  };
}
