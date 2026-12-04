{
  config,
  pkgs,
  lib,
  ...
}:
{
  config = {
    environment.systemPackages = with pkgs; [ fbset ];

    systemd.services.fbset-xedrmfb = {
      enable = true;
      description = "Set the initial xe framebuffer geometry";
      wantedBy = [ "getty.target" ];
      before = [ "getty@tty1.service" ];
      serviceConfig = {
        Type = "oneshot";
        ExecStart = (
          pkgs.writeShellScript "force-fb0-3072x1920" (
            builtins.concatStringsSep "\n" [
              "set -eu"
              "[ -r /sys/class/graphics/fb0/name ] || exit 0"
              "IFS= read -r fbName < /sys/class/graphics/fb0/name"
              "[ \"$fbName\" = xedrmfb ] || exit 0"
              "exec ${pkgs.fbset}/bin/fbset -fb /dev/fb0 -g 3072 1920 3072 1920 32"
            ]
          )
        );
      };
    };

    services.udev = {
      enable = true;
      extraRules = (
        builtins.concatStringsSep "," [
          "ACTION==\"add\""
          "SUBSYSTEM==\"graphics\""
          "KERNEL==\"fb0\""
          "ATTR{name}==\"xedrmfb\""
          "TAG+=\"systemd\""
          "ENV{SYSTEMD_WANTS}+=\"fbset-xedrmfb.service\""
        ]
      );
    };

    console = {
      enable = true;
      font = "latarcyrheb-sun32";
      # font = "Lat2-Terminus16";
      # keyMap = "us";
      useXkbConfig = true; # use xkb.options in tty.
    };
  };
}
