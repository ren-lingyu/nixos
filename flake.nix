{
  description = "NixOS configuration";

  nixConfig = {
    auto-optimise-store = true;
    substituters = [
      # "https://mirrors.ustc.edu.cn/nix-channels/store"
      # "https://mirror.sjtu.edu.cn/nix-channels/store"
      # "https://mirrors.tuna.tsinghua.edu.cn/nix-channels/store"
      "https://cache.nixos.org"
      "https://nix-community.cachix.org"
    ];
    trusted-public-keys = [
      "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
      "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
    ];
    extra-substituters = [ "https://noctalia.cachix.org" ];
    extra-trusted-public-keys = [
      "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4="
    ];
  };

  inputs = {
    nixpkgs = {
      # url = "github:NixOS/nixpkgs/nixos-unstable";
      url = "git+https://github.com/NixOS/nixpkgs?ref=refs/heads/nixos-unstable&shallow=1";
    };
    personal-nixpkgs = {
      url = "git+https://github.com/ren-lingyu/nixpkgs?ref=refs/heads/main&shallow=1";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    home-manager = {
      url = "git+https://github.com/nix-community/home-manager.git?ref=refs/heads/master&shallow=1";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-openclaw = {
      url = "git+https://github.com/openclaw/nix-openclaw.git?ref=refs/heads/main&shallow=1";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };
    agenix = {
      url = "git+https://github.com/ryantm/agenix.git?ref=refs/heads/main&shallow=1";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    agenix-rekey = {
      url = "git+https://github.com/oddlama/agenix-rekey.git?ref=refs/heads/main&shallow=1";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-flatpak = {
      url = "git+https://github.com/gmodena/nix-flatpak.git?ref=refs/tags/latest&shallow=1";
    };
    nixvirt = {
      url = "https://flakehub.com/f/AshleyYakeley/NixVirt/*.tar.gz";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nixos-wsl = {
      url = "git+https://github.com/nix-community/NixOS-WSL.git?ref=refs/heads/main&shallow=1";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nixos-anywhere = {
      url = "git+https://github.com/nix-community/nixos-anywhere.git?ref=refs/heads/main&shallow=1";
    };
    disko = {
      # url = "git+https://github.com/nix-community/disko.git?ref=refs/heads/master&shallow=1";
      follows = "nixos-anywhere/disko";
    };
    niri-flake = {
      url = "git+https://github.com/epireyn/niri-flake.git?ref=refs/heads/main&shallow=1";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    emarccs = {
      url = "git+https://github.com/ren-lingyu/emarccs.git?ref=refs/heads/main&shallow=1";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nixvim = {
      # the main branch of nixvim must be use in nixpkgs-unstable
      url = "git+https://github.com/nix-community/nixvim.git?ref=refs/heads/main&shallow=1";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    lem = {
      url = "git+https://github.com/lem-project/lem.git?ref=refs/heads/main&shallow=1";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    lean4-nix = {
      url = "git+https://github.com/lenianiva/lean4-nix.git?ref=refs/heads/main&shallow=1";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    git-agent-workflow = {
      url = "git+https://github.com/ren-lingyu/git-agent-workflow.git?ref=refs/heads/main&shallow=1";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    { self, ... }@inputs:
    inputs.personal-nixpkgs.lib.mkFlake inputs.nixpkgs
      ({ lib }: {
        inherit inputs;
        moduleLocation = __curPos.file;
        llib = inputs.personal-nixpkgs.lib.mergeAttrsRecursive { allowOverrides = false; } [
          { inherit (inputs.personal-nixpkgs.lib) mkOverlays tests; }
          (import ./lib { inherit lib; })
        ];
        lpkgs = import ./pkgs {
          inherit lib;
          llib = { inherit (inputs.personal-nixpkgs.lib) packages; };
          overlays = {
            emarccs = inputs.emarccs.overlays.default;
            git-agent-workflow = inputs.git-agent-workflow.overlays.default;
            lean4 = final_: prev_: {
              lean4 = inputs.lean4-nix.packages.${final_.stdenv.hostPlatform.system}.lean-bin;
            };
            lem = inputs.lem.overlays.default;
          };
        };
      })
      (
        {
          llib,
          lpkgs,
          config,
          lib,
          ...
        }@fpArgs:
        {
          imports = [ inputs.agenix-rekey.flakeModule ];

          options = {
            modules = lib.mkOption { type = lib.types.raw; };
          };

          config = {
            debug = true;

            systems = [ "x86_64-linux" ];

            modules = import ./modules {
              inherit lib llib;
              inputs = {
                nixosSystem = inputs.nixpkgs.lib.nixosSystem;
                overlays = {
                  inherit (lpkgs.overlays) share editor;
                  niri = inputs.niri-flake.overlays.niri;
                  openclaw = inputs.nix-openclaw.overlays.default;
                };
                nixosModules = {
                  local = lpkgs.nixosModule;
                  home-manager = inputs.home-manager.nixosModules.home-manager;
                  agenix = inputs.agenix.nixosModules.default;
                  agenix-rekey = inputs.agenix-rekey.nixosModules.default;
                  disko = inputs.disko.nixosModules.disko;
                  nix-flatpak = inputs.nix-flatpak.nixosModules.nix-flatpak;
                  nixvirt = inputs.nixvirt.nixosModules.default;
                  nixos-wsl = inputs.nixos-wsl.nixosModules.default;
                  openclaw = inputs.nix-openclaw.nixosModules.openclaw-gateway;
                };
                homeModules = {
                  local = lpkgs.homeModule;
                  nixvim = inputs.nixvim.homeModules.nixvim;
                  niri = inputs.niri-flake.homeModules.niri;
                };
              };
            };

            flake.nixosConfigurations = llib.modules.nixosConfigurationsOf config.modules.closures;

            perSystem =
              {
                inputs',
                config,
                pkgs,
                lib,
                ...
              }:
              {
                nixpkgs.overlays = [ lpkgs.overlays.legacy ];

                legacyPackages = pkgs.legacyPackages;

                checks = import ./tests {
                  inherit lib pkgs llib;
                  inherit (fpArgs.config.flake) nixosConfigurations;
                  resources = fpArgs.config.modules;
                };

                devShells = {
                  deploy = pkgs.mkShell { nativeBuildInputs = [ inputs'.nixos-anywhere.packages.default ]; };
                  secret = pkgs.mkShell {
                    nativeBuildInputs = [
                      config.agenix-rekey.package
                      pkgs.age-plugin-yubikey
                    ];
                  };
                };

                agenix-rekey.agePackage = pkgs.rage-armored;

                treefmt = {
                  flakeCheck = true;
                  settings.excludes = [
                    "**/flake.lock"
                    "*.age"
                    "*.patch"
                    "LICENSE"
                    "flake.lock"
                  ];
                };
              };
          };
        }
      );
}
