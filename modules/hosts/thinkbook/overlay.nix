{ }: final_: prev_: {
  thinkbook = final_.callHost "thinkbook" {
    number = 2;

    users = {
      primary = 1000;
    };

    monitors = {
      "eDP-1" = {
        name = "eDP-1";
        role = "default";
        mode = {
          width = 3072;
          height = 1920;
          refresh = 60.0;
        };
        scale = 1.6;
      };
      "HDMI-A-1" = {
        name = "HDMI-A-1";
        role = null;
        mode = null;
        scale = 1.0;
      };
    };

    publicIpAddress = null;

    wireguard = {
      publicKey = "XASMyK2E6Jluj1jjsWc4eNXOA5OwjW3E5HlCCocK/BE=";
      privateKey = ./wireguard.private.age;
      listenPort = null;
      endpoint = null;
    };

    identity = {
      rootAccess = true;
      keys = {
        ssh = {
          type = "ed25519";
          public = {
            key = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOyNxiBW0UgXKhVHB1yo7iFjiVowkIpqNidWKbmual27";
            ageRecipient = "age1ftcurndrgcxtcqd7p4r0z5mwavrt9ux9slvd3zlxqgzn4vs54vqqg0xk3m";
            path = "/etc/ssh/ssh_host_ed25519_key.pub";
          };
          private = {
            key = ./ssh.private.age;
            path = "/etc/ssh/ssh_host_ed25519_key";
          };
        };
      };
    };

    nixosModule = {
      imports = [
        final_.inputs.nixosModules.nix-flatpak
        final_.inputs.nixosModules.nixvirt
        ./os
      ];

      networking.hostName = "nixos";

      self = {
        bluetooth.enable = true;
        bootManager.enable = true;
        networkmanager.enable = true;
        power.enable = true;
        wireguard.firewall.restrictOutput = false;
      };

      nixpkgs.config = {
        allowUnfreePackages = [
          "feishu"
          "firefox-esr-140-bin-unwrapped"
          "github-copilot-cli"
          "microsoft-edge"
          "rar"
          "unrar"
          "zoom"
        ];
        permittedInsecurePackages = [ "firefox-esr-140-bin-unwrapped-140.17.0esr" ];
      };

      self.xdg.createUserDirectories = true;
      services.flatpak.enable = true;
    };
  };
}
