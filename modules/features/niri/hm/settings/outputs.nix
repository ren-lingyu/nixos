{
  config,
  pkgs,
  lib,
  ...
}:
let
  cfg = config.self.features.niri;

  monitorRoleToOutputList_ = {
    "default" = [ "default" ];
  };
in
{
  config = lib.mkIf (cfg.enable && cfg.niri.enable) {
    programs.niri.settings.outputs = lib.foldlAttrs (
      x_: hostMonitorName_: hostMonitor_:
      (builtins.foldl' (
        y_: niriOutput_:
        (
          y_
          // {
            "${niriOutput_}" = lib.foldl' lib.recursiveUpdate { } [
              {
                name = hostMonitor_.name;
                enable = true;
                focus-at-startup = false;
                transform = {
                  rotation = 0;
                  flipped = false;
                };
              }
              (lib.optionalAttrs (hostMonitor_.mode != null) {
                mode = {
                  width = hostMonitor_.mode.width;
                  height = hostMonitor_.mode.height;
                }
                // lib.optionalAttrs (hostMonitor_.mode.refresh != null) { refresh = hostMonitor_.mode.refresh; };
              })
              (lib.optionalAttrs (hostMonitor_.scale != null) { scale = hostMonitor_.scale; })
              (lib.optionalAttrs (hostMonitor_.role == "default") {
                focus-at-startup = true;
                position = {
                  x = 0;
                  y = 0;
                };
              })
            ];
          }
        )
      ) x_ ([ hostMonitor_.name ]))
    ) { } config.self.features.niri.monitors;
  };
}
