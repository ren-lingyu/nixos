{ }: final_: prev_: {
  aliyun = final_.callHost "aliyun" (rec {
    number = 3;

    users = {
      primary = 1000;
    };

    monitors = { };

    publicIpAddress = "39.97.244.246";

    wireguard = {
      publicKey = "NR1Zb8NAO2TpywtE9uZsftU8EWytnUWwOlVMDppZuww=";
      privateKey = ./wireguard.private.age;
      listenPort = 51820;
      endpoint = {
        address = publicIpAddress;
        port = wireguard.listenPort;
      };
    };

    identity = {
      rootAccess = false;
      keys = {
        ssh = {
          type = "ed25519";
          public = {
            key = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAILI3dfdpwVhrRohWXLm694Y21dS2JeIpWN8CJcwURtl5";
            ageRecipient = "age1t4f2nej3l3nzm2m62hmwdmprymgm3ychhmkp7qnd8lk4du95xvgqlhj06j";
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
