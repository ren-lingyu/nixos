{
  host,
  pkgs,
  lib,
  llib,
  ...
}:
{
  imports = [
    ./bluetooth.nix
    ./boot-manager.nix
    ./identity.nix
    ./networkmanager.nix
    ./power.nix
    ./secrets.nix
    ./ssh-targets.nix
    ./wireguard.nix
  ];

  options = {
    self.xdg.createUserDirectories = lib.mkEnableOption "XDG user directory creation";
    self.monitors = lib.mkOption {
      type = llib.types.monitors;
      readOnly = true;
      default = host.monitors;
      description = "Static monitor declarations for this Host.";
    };
  };

  config = {
    nix = {
      settings = {
        experimental-features = [
          "nix-command"
          "flakes"
        ];
        sandbox = true;
      };
      gc = {
        automatic = true;
        dates = "weekly";
        options = "--delete-older-than 7d";
      };
    };

    environment = {
      systemPackages = with pkgs; [
        vim
        curl
        wget
        gnutar
        gzip
        ncurses
        kitty.terminfo
        foot.terminfo
        tmux.terminfo
        age
        ssh-to-age
        ssh-to-pgp
      ];
    };

    networking = {
      nftables.enable = true;
      firewall.enable = true;
    };

    services.userborn = {
      enable = true;
      package = pkgs.userborn;
    };

    age = {
      identityPaths =
        assert lib.assertMsg (
          (host.identity.keys.ssh.private.path or null) != null
        ) "OS agenix requires a Host SSH identity path.";
        [ host.identity.keys.ssh.private.path ];
      rekey = {
        storageMode = "derivation";
        masterIdentities = [
          {
            identity = "/var/lib/master-key";
            pubkey = "age1zds7ax4umgu9wjwn7yvp4gndv6fl7h2f8ycwa0edx2pgcdqq53ds9jlxt9";
          }
          {
            identity = (builtins.toFile "yubikey-age-identity.pub" "AGE-PLUGIN-YUBIKEY-103W9VQ5ZGQSWUMG8DVKUQ");
            pubkey = "age1yubikey1qd0j85pkw0a6zjt4xy7ez0t7ehc6u9dqwjgjj5hh55dftvzlk9hyuxgl6c9";
          }
        ];
        hostPubkey =
          assert lib.assertMsg (
            (host.identity.keys.ssh.public.key or null) != null
          ) "OS agenix-rekey requires a Host SSH public key.";
          host.identity.keys.ssh.public.key;
      };
    };

    systemd.services = {
      "user@" = {
        after = [ "agenix-install-secrets.service" ];
        overrideStrategy = "asDropin";
      };
    };

    programs.git = {
      enable = true;
      package = pkgs.gitFull;
    };

    home-manager = {
      useGlobalPkgs = true;
      useUserPackages = true;
      backupFileExtension = "bak";
    };
  };
}
