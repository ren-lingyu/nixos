{
  config,
  pkgs,
  lib,
  ...
}:
{
  config = lib.mkIf config.services.flatpak.enable {
    systemd.services.flatpak-managed-install = {
      wants = [ "network-online.target" ];
      after = [ "network-online.target" ];
    };

    xdg.portal.enable = lib.mkForce true;

    environment.systemPackages = [ pkgs.wemeet-portal-source ];

    services.flatpak =
      let
        flatpakPackages = {
          flatseal = {
            appId = "com.github.tchx84.Flatseal";
            origin = "flathub";
          };
          wechat = {
            appId = "com.tencent.WeChat";
            origin = "flathub";
          };
          qq = {
            appId = "com.qq.QQ";
            origin = "flathub";
          };
          wemeet = {
            appId = "com.tencent.wemeet";
            origin = "flathub";
          };
        };
      in
      {
        package = pkgs.flatpak;
        uninstallUnmanaged = true;
        update = {
          onActivation = true;
          auto = {
            enable = false;
            onCalendar = "weekly";
          };
        };
        remotes = [
          {
            name = "flathub";
            location = "https://flathub.org/repo/flathub.flatpakrepo";
          }
        ];
        packages = [
          flatpakPackages.flatseal
          flatpakPackages.wemeet
          flatpakPackages.wechat
          flatpakPackages.qq
        ];
        overrides = {
          global = {
            Environment = { };
            Context = {
              sockets = [
                "x11"
                "wayland"
                # "fallback-x11"
              ];
              shared = [ "network" ];
              devices = [ "all" ];
              features = [ "bluetooth" ];
              filesystems = [
                "xdg-pictures"
                "xdg-download"
                "xdg-documents"
                "xdg-desktop"
              ];
            };
          };
          "${flatpakPackages.wemeet.appId}" = {
            Environment = {
              LD_PRELOAD = "${pkgs.wemeet-portal-source}/lib/libwemeet-portal-source.so";
            };
            Context = {
              filesystems = [
                "xdg-documents/TencentMeeting:create"
                "${pkgs.wemeet-portal-source}:ro"
              ];
            };
          };
          "${flatpakPackages.wechat.appId}" = {
            Context = {
              filesystems = [ "xdg-documents/xwechat_files:create" ];
            };
          };
          "${flatpakPackages.qq.appId}" = {
            Context = {
              filesystems = [ "xdg-documents/Tencent Files:create" ];
            };
          };
        };
      };
  };
}
