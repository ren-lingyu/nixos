{
  config,
  pkgs,
  lib,
  ...
}@args:
let
  cfg = config.self.features.file-manager;
  osConfig = args.osConfig or { };
in
{
  options.self.features.file-manager = {
    enable = lib.mkEnableOption "Home Manager file manager integration";
    fileChooser.enable = lib.mkEnableOption "Yazi file chooser";
    wayfile.enable = lib.mkEnableOption "Wayfile directory handler";
  };

  config = lib.mkIf config.self.features.file-manager.enable {
    self.features.file-manager = {
      fileChooser.enable = lib.mkDefault (
        (osConfig.self.features.file-manager.enable or false)
        && (osConfig.self.features.file-manager.fileChooser.enable or false)
      );
      wayfile.enable = lib.mkDefault (
        (config.self.features.niri.enable or false) && (config.self.features.niri.niri.enable or false)
      );
    };

    assertions = [
      {
        assertion = (
          builtins.any (x_: x_) [
            (!cfg.fileChooser.enable)
            config.xdg.terminal-exec.enable
          ]
        );
        message = "`self.features.file-manager.fileChooser.enable = true` requires `xdg.terminal-exec.enable = true`.";
      }
    ];

    programs.yazi = {
      enable = true;
      package = pkgs.yazi;
      enableZshIntegration = config.programs.zsh.enable;
      enableBashIntegration = config.programs.bash.enable;
      extraPackages = [
        pkgs.fd
        pkgs.ripgrep
        pkgs.fzf
        pkgs.zoxide
      ];
    };

    programs.wayfile = lib.mkIf cfg.wayfile.enable {
      enable = cfg.wayfile.enable;
      package = pkgs.wayfile;
      mimeTypes = [ "inode/directory" ];
    };

    xdg = {
      mimeApps = {
        enable = true;
        defaultApplications = lib.mkIf (!cfg.wayfile.enable) { "inode/directory" = "yazi.desktop"; };
      };
      portal = lib.mkIf cfg.fileChooser.enable {
        enable = true;
        extraPortals = [ pkgs.xdg-desktop-portal-termfilechooser ];
        config.common."org.freedesktop.impl.portal.FileChooser" = [ "termfilechooser" ];
      };
      configFile = {
        "xdg-desktop-portal-termfilechooser/config" = lib.mkIf cfg.fileChooser.enable {
          enable = true;
          target = "xdg-desktop-portal-termfilechooser/config";
          text = (
            builtins.concatStringsSep "\n" [
              "[filechooser]"
              "cmd=${pkgs.xdg-desktop-portal-termfilechooser}/share/xdg-desktop-portal-termfilechooser/yazi-wrapper.sh"
              "default_dir=$HOME"
              "env=TERMCMD=${lib.getExe config.xdg.terminal-exec.package}"
              "open_mode=suggested"
              "save_mode=suggested"
              ""
            ]
          );
        };
      };
    };
  };
}
