{ }: final_: prev_: {
  spaceship = final_.callHost "spaceship" (rec {
    number = 5;

    users = {
      primary = 1000;
    };

    monitors = { };

    publicIpAddress = "153.79.248.154";

    wireguard = {
      publicKey = "7yEl0r0JMiP8BrRuO/cLMr+ZmAZ0t2UDeLDGBiMCqAE=";
      privateKey = ./wireguard.private.age;
      listenPort = 51820;
      endpoint = {
        address = publicIpAddress;
        port = wireguard.listenPort;
      };
    };

    identity = {
      rootAccess = false;
      keys.ssh = {
        type = "ed25519";
        public = {
          key = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIJyaWDekD3Sf6PJsxZ3C24CgpxLyDDVBcn6xbTwsSXby";
          ageRecipient = "age17yrckwgzvfpk82fmcz7ltlevpzn7sud2lh6586dqacv9s80y9fzqwgwq4v";
          path = "/etc/ssh/ssh_host_ed25519_key.pub";
        };
        private = {
          key = ./ssh.private.age;
          path = "/etc/ssh/ssh_host_ed25519_key";
        };
      };
    };

    nixosModule = {
      imports = [
        final_.inputs.nixosModules.disko
        ./os
      ];

      self = {
        bluetooth.enable = false;
        bootManager.enable = false;
        networkmanager.enable = false;
        power.enable = false;
        wireguard.firewall.restrictOutput = true;
      };
    };
  });
}
