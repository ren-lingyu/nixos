{ config, lib, ... }: {
  imports = [
    ./disk-config.nix
    ./hardware-configuration.nix
  ];

  config = {
    nixpkgs.hostPlatform = "x86_64-linux";

    nix.settings.trusted-users = [
      "@wheel"
      "root"
    ];

    networking = {
      useNetworkd = true;
      useDHCP = lib.mkDefault true;
    };

    time.timeZone = "Asia/Shanghai";
    i18n.defaultLocale = "en_US.UTF-8";

    boot.loader.grub = {
      enable = true;
      efiSupport = false;
    };

    zramSwap.enable = true;
    services.fstrim.enable = true;
    services.qemuGuest.enable = true;

    users = {
      mutableUsers = false;
      users = {
        root = {
          name = "root";
          hashedPassword = "!";
        };
        "${builtins.toString config.self.host.users.primary}" = {
          uid = config.self.host.users.primary;
          isNormalUser = true;
          extraGroups = [ "wheel" ];
          openssh.authorizedKeys.keys = [
            "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAILCnfaTNuw0Wxh4CfReEKqqU2rT8HqPG/M1HmiDwr0Ry"
          ];
          hashedPassword = "$y$j9T$FS2DyduUJx/diW/zh.96N1$uDNu4wC4m6CG13FI8pghOnXQ1Zb.D8FH10jy163kX25";
        };
      };
    };

    services.openssh = {
      enable = true;
      openFirewall = true;
      ports = [ 22 ];
      settings = {
        PubkeyAuthentication = true;
        PasswordAuthentication = false;
        KbdInteractiveAuthentication = false;
        PermitRootLogin = "no";
      };
    };

    security.sudo.wheelNeedsPassword = true;

    system.stateVersion = "26.11";
  };
}
