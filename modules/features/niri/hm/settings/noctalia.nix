{
  config,
  pkgs,
  lib,
  ...
}:
let
  cfg = config.self.features.niri;

  noctaliaNiriSettingsEnable = (
    builtins.all (x_: x_) [
      cfg.enable
      cfg.niri.enable
      config.programs.noctalia.enable
    ]
  );

  noctaliaCommand = [ (lib.getExe config.programs.noctalia.package) ];
in
{
  config = lib.mkIf noctaliaNiriSettingsEnable {
    programs.niri.settings = {
      spawn-at-startup = lib.mkAfter [ { argv = noctaliaCommand; } ];

      binds = {
        "Mod+D" = lib.mkForce {
          hotkey-overlay = {
            title = "Toggle Noctalia Launcher";
          };
          action.spawn = builtins.concatLists [
            noctaliaCommand
            [
              "msg"
              "panel-toggle"
              "launcher"
            ]
          ];
        };
        "Mod+C" = lib.mkForce {
          hotkey-overlay = {
            title = "Toggle Noctalia Control Center";
          };
          action.spawn = builtins.concatLists [
            noctaliaCommand
            [
              "msg"
              "panel-toggle"
              "control-center"
            ]
          ];
        };
        "Mod+S" = lib.mkForce {
          hotkey-overlay = {
            title = "Toggle Noctalia Settings";
          };
          action.spawn = builtins.concatLists [
            noctaliaCommand
            [
              "msg"
              "settings-toggle"
            ]
          ];
        };
        "Mod+N" = lib.mkForce {
          hotkey-overlay = {
            title = "Toggle Noctalia Notification";
          };
          action.spawn = builtins.concatLists [
            noctaliaCommand
            [
              "msg"
              "panel-toggle"
              "control-center"
              "notifications"
            ]
          ];
        };

        "Mod+Shift+C" = lib.mkForce {
          hotkey-overlay = {
            title = "Toggle Noctalia Clipboard";
          };
          action.spawn = builtins.concatLists [
            noctaliaCommand
            [
              "msg"
              "panel-toggle"
              "clipboard"
            ]
          ];
        };

        "Super+Alt+S" = lib.mkForce {
          hotkey-overlay = {
            title = "Suspend";
          };
          action.spawn-sh = builtins.concatStringsSep " && " [
            "${lib.getExe config.programs.niri.package} msg action power-off-monitors"
            "${pkgs.systemd}/bin/systemctl suspend"
          ];
        };

        "XF86AudioRaiseVolume" = lib.mkForce {
          allow-when-locked = true;
          action.spawn = builtins.concatLists [
            noctaliaCommand
            [
              "msg"
              "volume-up"
            ]
          ];
        };
        "XF86AudioLowerVolume" = lib.mkForce {
          allow-when-locked = true;
          action.spawn = builtins.concatLists [
            noctaliaCommand
            [
              "msg"
              "volume-down"
            ]
          ];
        };
        "XF86AudioMute" = lib.mkForce {
          allow-when-locked = true;
          action.spawn = builtins.concatLists [
            noctaliaCommand
            [
              "msg"
              "volume-mute"
            ]
          ];
        };
        "XF86MonBrightnessUp" = lib.mkForce {
          allow-when-locked = true;
          action.spawn = builtins.concatLists [
            noctaliaCommand
            [
              "msg"
              "brightness-up"
            ]
          ];
        };
        "XF86MonBrightnessDown" = lib.mkForce {
          allow-when-locked = true;
          action.spawn = builtins.concatLists [
            noctaliaCommand
            [
              "msg"
              "brightness-down"
            ]
          ];
        };
      };
    };
  };
}
