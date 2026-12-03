{
  config,
  osConfig,
  pkgs,
  lib,
  ...
}:
let
  cfg = config.self.features.niri;
in
{
  config = lib.mkIf (cfg.enable && cfg.niri.enable) {
    programs.niri.settings.binds = {
      "Mod+Shift+Slash" = {
        action.show-hotkey-overlay = [ ];
      };
      "Mod+E" = lib.mkIf config.programs.emacs.enable {
        hotkey-overlay = {
          title = "Run an Editor: Emacs";
        };
        action.spawn = [ "${lib.getExe' config.programs.emacs.package "emacs"}" ];
      };
      "Mod+Shift+E" = lib.mkIf config.services.emacs.enable {
        hotkey-overlay = {
          title = "Run an Editor: Emacs (Client)";
        };
        action.spawn = [
          "${lib.getExe' config.services.emacs.package "emacsclient"}"
          "-c"
        ];
      };
      "Mod+T" = lib.mkIf config.xdg.terminal-exec.enable {
        hotkey-overlay = {
          title = "Open a Terminal";
        };
        action.spawn = [ "${lib.getExe config.xdg.terminal-exec.package}" ];
      };
      "Mod+B" = {
        hotkey-overlay = {
          title = "Run a Browser";
        };
        action.spawn = [
          "${pkgs.xdg-utils}/bin/xdg-open"
          "https://"
        ];
      };
      "Mod+M" = lib.mkIf config.programs.thunderbird.enable {
        hotkey-overlay = {
          title = "Run a Mail Client: Thunderbird";
        };
        action.spawn = [ "${lib.getExe config.programs.thunderbird.package}" ];
      };
      # "Mod+N" = lib.mkIf osConfig.programs.clash-verge.enable {
      #   hotkey-overlay = { title = "Open VPN: Clash-Verge"; };
      #   action.spawn = [ "${lib.getExe osConfig.programs.clash-verge.package}" ];
      # };
      "Mod+P" = lib.mkIf config.programs.keepassxc.enable {
        hotkey-overlay = {
          title = "Open Password Manager: KeePassXC";
        };
        action.spawn = [ "${lib.getExe config.programs.keepassxc.package}" ];
      };
      "Mod+D" = lib.mkIf config.programs.fuzzel.enable {
        hotkey-overlay = {
          title = "Run an Application: fuzzel";
        };
        action.spawn = [ "${lib.getExe config.programs.fuzzel.package}" ];
      };
      "Mod+Z" = lib.mkIf config.programs.zathura.enable {
        hotkey-overlay = {
          title = "Open PDF Viewer: zathura";
        };
        action.spawn = [ "${lib.getExe config.programs.zathura.package}" ];
      };
      "Super+Alt+L" = lib.mkIf config.programs.swaylock.enable {
        allow-when-locked = true;
        hotkey-overlay = {
          title = "Lock the Screen: swaylock";
        };
        action.spawn = [
          "${lib.getExe config.programs.swaylock.package}"
          "-f"
        ];
      };
      "XF86AudioRaiseVolume" = {
        allow-when-locked = true;
        action.spawn = [
          "wpctl"
          "set-volume"
          "@DEFAULT_AUDIO_SINK@"
          "0.1+"
          "-l"
          "1.0"
        ];
      };
      "XF86AudioLowerVolume" = {
        allow-when-locked = true;
        action.spawn = [
          "wpctl"
          "set-volume"
          "@DEFAULT_AUDIO_SINK@"
          "0.1-"
        ];
      };
      "XF86AudioMute" = {
        allow-when-locked = true;
        action.spawn = [
          "wpctl"
          "set-mute"
          "@DEFAULT_AUDIO_SINK@"
          "toggle"
        ];
      };
      "XF86AudioMicMute" = {
        allow-when-locked = true;
        action.spawn = [
          "wpctl"
          "set-mute"
          "@DEFAULT_AUDIO_SOURCE@"
          "toggle"
        ];
      };
      "XF86AudioPlay" = {
        allow-when-locked = true;
        action.spawn = [
          "playerctl"
          "play-pause"
        ];
      };
      "XF86AudioStop" = {
        allow-when-locked = true;
        action.spawn = [
          "playerctl"
          "stop"
        ];
      };
      "XF86AudioPrev" = {
        allow-when-locked = true;
        action.spawn = [
          "playerctl"
          "previous"
        ];
      };
      "XF86AudioNext" = {
        allow-when-locked = true;
        action.spawn = [
          "playerctl"
          "next"
        ];
      };
      "XF86MonBrightnessUp" = {
        allow-when-locked = true;
        action.spawn = [
          "brightnessctl"
          "--class=backlight"
          "set"
          "+10%"
        ];
      };
      "XF86MonBrightnessDown" = {
        allow-when-locked = true;
        action.spawn = [
          "brightnessctl"
          "--class=backlight"
          "set"
          "10%-"
        ];
      };
      "Mod+O" = {
        repeat = false;
        action.toggle-overview = [ ];
      };
      "Mod+Q" = {
        repeat = false;
        action.close-window = [ ];
      };
      "Mod+Left" = {
        action.focus-column-left = [ ];
      };
      "Mod+Down" = {
        action.focus-window-down = [ ];
      };
      "Mod+Up" = {
        action.focus-window-up = [ ];
      };
      "Mod+Right" = {
        action.focus-column-right = [ ];
      };
      "Mod+H" = {
        action.focus-column-left = [ ];
      };
      "Mod+J" = {
        action.focus-window-down = [ ];
      };
      "Mod+K" = {
        action.focus-window-up = [ ];
      };
      "Mod+L" = {
        action.focus-column-right = [ ];
      };
      "Mod+Ctrl+Left" = {
        action.move-column-left = [ ];
      };
      "Mod+Ctrl+Down" = {
        action.move-window-down = [ ];
      };
      "Mod+Ctrl+Up" = {
        action.move-window-up = [ ];
      };
      "Mod+Ctrl+Right" = {
        action.move-column-right = [ ];
      };
      "Mod+Ctrl+H" = {
        action.move-column-left = [ ];
      };
      "Mod+Ctrl+J" = {
        action.move-window-down = [ ];
      };
      "Mod+Ctrl+K" = {
        action.move-window-up = [ ];
      };
      "Mod+Ctrl+L" = {
        action.move-column-right = [ ];
      };
      "Mod+Home" = {
        action.focus-column-first = [ ];
      };
      "Mod+End" = {
        action.focus-column-last = [ ];
      };
      "Mod+Ctrl+Home" = {
        action.move-column-to-first = [ ];
      };
      "Mod+Ctrl+End" = {
        action.move-column-to-last = [ ];
      };
      "Mod+Shift+Left" = {
        action.focus-monitor-left = [ ];
      };
      "Mod+Shift+Down" = {
        action.focus-monitor-down = [ ];
      };
      "Mod+Shift+Up" = {
        action.focus-monitor-up = [ ];
      };
      "Mod+Shift+Right" = {
        action.focus-monitor-right = [ ];
      };
      "Mod+Shift+H" = {
        action.focus-monitor-left = [ ];
      };
      "Mod+Shift+J" = {
        action.focus-monitor-down = [ ];
      };
      "Mod+Shift+K" = {
        action.focus-monitor-up = [ ];
      };
      "Mod+Shift+L" = {
        action.focus-monitor-right = [ ];
      };
      "Mod+Shift+Ctrl+Left" = {
        action.move-column-to-monitor-left = [ ];
      };
      "Mod+Shift+Ctrl+Down" = {
        action.move-column-to-monitor-down = [ ];
      };
      "Mod+Shift+Ctrl+Up" = {
        action.move-column-to-monitor-up = [ ];
      };
      "Mod+Shift+Ctrl+Right" = {
        action.move-column-to-monitor-right = [ ];
      };
      "Mod+Shift+Ctrl+H" = {
        action.move-column-to-monitor-left = [ ];
      };
      "Mod+Shift+Ctrl+J" = {
        action.move-column-to-monitor-down = [ ];
      };
      "Mod+Shift+Ctrl+K" = {
        action.move-column-to-monitor-up = [ ];
      };
      "Mod+Shift+Ctrl+L" = {
        action.move-column-to-monitor-right = [ ];
      };
      "Mod+Page_Down" = {
        action.focus-workspace-down = [ ];
      };
      "Mod+Page_Up" = {
        action.focus-workspace-up = [ ];
      };
      "Mod+U" = {
        action.focus-workspace-down = [ ];
      };
      "Mod+I" = {
        action.focus-workspace-up = [ ];
      };
      "Mod+Ctrl+Page_Down" = {
        action.move-column-to-workspace-down = [ ];
      };
      "Mod+Ctrl+Page_Up" = {
        action.move-column-to-workspace-up = [ ];
      };
      "Mod+Ctrl+U" = {
        action.move-column-to-workspace-down = [ ];
      };
      "Mod+Ctrl+I" = {
        action.move-column-to-workspace-up = [ ];
      };
      "Mod+Shift+Page_Down" = {
        action.move-workspace-down = [ ];
      };
      "Mod+Shift+Page_Up" = {
        action.move-workspace-up = [ ];
      };
      "Mod+Shift+U" = {
        action.move-workspace-down = [ ];
      };
      "Mod+Shift+I" = {
        action.move-workspace-up = [ ];
      };
      "Mod+WheelScrollDown" = {
        cooldown-ms = 150;
        action.focus-workspace-down = [ ];
      };
      "Mod+WheelScrollUp" = {
        cooldown-ms = 150;
        action.focus-workspace-up = [ ];
      };
      "Mod+Ctrl+WheelScrollDown" = {
        cooldown-ms = 150;
        action.move-column-to-workspace-down = [ ];
      };
      "Mod+Ctrl+WheelScrollUp" = {
        cooldown-ms = 150;
        action.move-column-to-workspace-up = [ ];
      };
      "Mod+WheelScrollRight" = {
        action.focus-column-right = [ ];
      };
      "Mod+WheelScrollLeft" = {
        action.focus-column-left = [ ];
      };
      "Mod+Ctrl+WheelScrollRight" = {
        action.move-column-right = [ ];
      };
      "Mod+Ctrl+WheelScrollLeft" = {
        action.move-column-left = [ ];
      };
      "Mod+Shift+WheelScrollDown" = {
        action.focus-column-right = [ ];
      };
      "Mod+Shift+WheelScrollUp" = {
        action.focus-column-left = [ ];
      };
      "Mod+Ctrl+Shift+WheelScrollDown" = {
        action.move-column-right = [ ];
      };
      "Mod+Ctrl+Shift+WheelScrollUp" = {
        action.move-column-left = [ ];
      };
      "Mod+1" = {
        action.focus-workspace = [ 1 ];
      };
      "Mod+2" = {
        action.focus-workspace = [ 2 ];
      };
      "Mod+3" = {
        action.focus-workspace = [ 3 ];
      };
      "Mod+4" = {
        action.focus-workspace = [ 4 ];
      };
      "Mod+5" = {
        action.focus-workspace = [ 5 ];
      };
      "Mod+6" = {
        action.focus-workspace = [ 6 ];
      };
      "Mod+7" = {
        action.focus-workspace = [ 7 ];
      };
      "Mod+8" = {
        action.focus-workspace = [ 8 ];
      };
      "Mod+9" = {
        action.focus-workspace = [ 9 ];
      };
      "Mod+Ctrl+1" = {
        action.move-column-to-workspace = [ 1 ];
      };
      "Mod+Ctrl+2" = {
        action.move-column-to-workspace = [ 2 ];
      };
      "Mod+Ctrl+3" = {
        action.move-column-to-workspace = [ 3 ];
      };
      "Mod+Ctrl+4" = {
        action.move-column-to-workspace = [ 4 ];
      };
      "Mod+Ctrl+5" = {
        action.move-column-to-workspace = [ 5 ];
      };
      "Mod+Ctrl+6" = {
        action.move-column-to-workspace = [ 6 ];
      };
      "Mod+Ctrl+7" = {
        action.move-column-to-workspace = [ 7 ];
      };
      "Mod+Ctrl+8" = {
        action.move-column-to-workspace = [ 8 ];
      };
      "Mod+Ctrl+9" = {
        action.move-column-to-workspace = [ 9 ];
      };
      "Mod+BracketLeft" = {
        action.consume-or-expel-window-left = [ ];
      };
      "Mod+BracketRight" = {
        action.consume-or-expel-window-right = [ ];
      };
      "Mod+Comma" = {
        action.consume-window-into-column = [ ];
      };
      "Mod+Period" = {
        action.expel-window-from-column = [ ];
      };
      "Mod+R" = {
        action.switch-preset-column-width = [ ];
      };
      "Mod+Shift+R" = {
        action.switch-preset-window-height = [ ];
      };
      "Mod+Ctrl+R" = {
        action.reset-window-height = [ ];
      };
      "Mod+F" = {
        action.maximize-column = [ ];
      };
      "Mod+Shift+F" = {
        action.fullscreen-window = [ ];
      };
      "Mod+Ctrl+F" = {
        action.expand-column-to-available-width = [ ];
      };
      "Mod+C" = {
        action.center-column = [ ];
      };
      "Mod+Ctrl+C" = {
        action.center-visible-columns = [ ];
      };
      "Mod+Minus" = {
        action.set-column-width = [ "-10%" ];
      };
      "Mod+Equal" = {
        action.set-column-width = [ "+10%" ];
      };
      "Mod+Shift+Minus" = {
        action.set-window-height = [ "-10%" ];
      };
      "Mod+Shift+Equal" = {
        action.set-window-height = [ "+10%" ];
      };
      "Mod+V" = {
        action.toggle-window-floating = [ ];
      };
      "Mod+Shift+V" = {
        action.switch-focus-between-floating-and-tiling = [ ];
      };
      "Mod+W" = {
        action.toggle-column-tabbed-display = [ ];
      };
      "Mod+Space" = {
        action.switch-layout = [ "next" ];
      };
      "Mod+Shift+Space" = {
        action.switch-layout = [ "prev" ];
      };
      "Print" = {
        action.screenshot = [ ];
      };
      "Ctrl+Print" = {
        action.screenshot-screen = [ ];
      };
      "Alt+Print" = {
        action.screenshot-window = [ ];
      };
      "Mod+Escape" = {
        allow-inhibiting = false;
        action.toggle-keyboard-shortcuts-inhibit = [ ];
      };
      "Mod+Shift+Q" = {
        hotkey-overlay = {
          title = "Quit Niri";
        };
        action.quit = [ ];
      };
      "Ctrl+Alt+Delete" = {
        action.quit = [ ];
      };
    };
  };
}
