{
  description = "NixOS configuration";

  nixConfig = {
    auto-optimise-store = true;
    substituters = [
      "https://mirrors.ustc.edu.cn/nix-channels/store"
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
      url = "git+https://github.com/sodiboo/niri-flake.git?ref=refs/heads/main&shallow=1";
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
        specialArgs = {
          rootPath = ./.;
        };
      })
      (
        {
          rootPath,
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
            nixosConfigurations = lib.mkOption { type = lib.types.raw; };
          };

          config = {
            debug = true;

            systems = [ "x86_64-linux" ];

            modules = import ./modules {
              inherit lib llib;
              specialArgs = { inherit llib rootPath; };
              inputs = {
                overlays = {
                  inherit (lpkgs.overlays) share editor;
                  niri = inputs.niri-flake.overlays.niri;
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
                };
                homeModules = {
                  local = lpkgs.homeModule;
                  nixvim = inputs.nixvim.homeModules.nixvim;
                  niri = inputs.niri-flake.homeModules.niri;
                };
              };
            };

            nixosConfigurations =
              let
                inherit (config.modules)
                  hosts
                  users
                  features
                  workloads
                  hostTopology
                  ;
              in
              {
                nixos = hosts.thinkbook {
                  features = {
                    agent = features.agent { };
                    editor = features.editor { };
                    file-manager = features.file-manager { fileChooser.enable = true; };
                    font = features.font { };
                    greeter = features.greeter { };
                    media = features.media { };
                    niri = features.niri {
                      niri.enable = true;
                      noctalia.enable = true;
                    };
                    proxy = features.proxy {
                      clash-verge.enable = true;
                      throne.enable = true;
                    };
                    shell = features.shell { };
                    texlive = features.texlive { };
                    x11-session = features.x11-session { };
                  };

                  workloads.wbo = workloads.wbo {
                    ip = hostTopology.aliyun.nodes.thinkbook;
                    port = 18000;
                    networkInterface = hostTopology.aliyun.name;
                    allowedSourceIp = hostTopology.aliyun.nodes.aliyun;
                  };

                  users."1000" = users.lingyu {
                    username = "lingyu";
                    features = {
                      agent = features.agent {
                        pi.enable = true;
                        codex.enable = true;
                        copilot.enable = true;
                      };
                      diagnostics = features.diagnostics { };
                      editor = features.editor (
                        { pkgs, ... }: {
                          defaultEditor = "neovim";
                          neovim.enable = true;
                          emacs.enable = true;
                          emacs.programs.package = pkgs.emacs-pgtk;
                          emacs.services.package = pkgs.emarccs-pgtk;
                          lem = {
                            enable = true;
                            package = pkgs.lem-webview;
                          };
                        }
                      );
                      file-manager = features.file-manager { };
                      font = features.font { };
                      media = features.media { };
                      niri = features.niri {
                        niri.enable = true;
                        waybar.enable = false;
                      };
                      office = features.office { };
                      shell = features.shell { };
                      terminal = features.terminal { };
                      x11-session = features.x11-session { };
                    };
                  };
                };

                nixos-matebook = hosts.matebook {
                  features = {
                    agent = features.agent { };
                    editor = features.editor { };
                    file-manager = features.file-manager { fileChooser.enable = true; };
                    font = features.font { };
                    greeter = features.greeter { };
                    niri = features.niri {
                      niri.enable = true;
                      noctalia.enable = true;
                    };
                    proxy = features.proxy { clash-verge.enable = true; };
                    shell = features.shell { };
                  };

                  users."1000" = users.lingyu {
                    username = "lingyu";
                    features = {
                      agent = features.agent {
                        pi.enable = true;
                        codex.enable = true;
                        copilot.enable = true;
                      };
                      diagnostics = features.diagnostics { };
                      editor = features.editor (
                        { pkgs, ... }: {
                          defaultEditor = "neovim";
                          neovim.enable = true;
                          emacs.enable = true;
                          emacs.programs.package = pkgs.emacs-pgtk;
                          emacs.services.package = pkgs.emarccs-pgtk;
                        }
                      );
                      file-manager = features.file-manager { wayfile.enable = false; };
                      font = features.font { };
                      niri = features.niri {
                        niri.enable = true;
                        waybar.enable = false;
                      };
                      shell = features.shell { };
                      terminal = features.terminal { };
                    };
                  };
                };

                nixos-server = hosts.aliyun {
                  features.shell = features.shell { };
                  workloads.caddy = workloads.caddy {
                    ip = hostTopology.aliyun.nodes.thinkbook;
                    port = 18000;
                    networkInterface = hostTopology.aliyun.name;
                  };
                  users."1000" = users.minimal {
                    username = "lingyu";
                    features.shell = features.shell { };
                  };
                };

                nixos-wsl = hosts.wsl {
                  features = {
                    agent = features.agent { };
                    editor = features.editor { };
                    file-manager = features.file-manager { fileChooser.enable = true; };
                    font = features.font { };
                    shell = features.shell { };
                    texlive = features.texlive { };
                  };
                  users."1000" = users.lingyu {
                    username = "lingyu";
                    features = {
                      agent = features.agent {
                        pi.enable = true;
                        codex.enable = true;
                        copilot.enable = true;
                      };
                      diagnostics = features.diagnostics { };
                      editor = features.editor {
                        defaultEditor = "neovim";
                        neovim.enable = true;
                        emacs.enable = true;
                      };
                      file-manager = features.file-manager { };
                      font = features.font { };
                      shell = features.shell { };
                      terminal = features.terminal { };
                    };
                  };
                };
              };

            flake.nixosConfigurations = lib.mapAttrs (
              _: host:
              inputs.nixpkgs.lib.nixosSystem {
                system = null;
                modules = [ host.nixosModule ];
                inherit (host) specialArgs;
              }
            ) config.nixosConfigurations;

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
                  resources = fpArgs.config.modules;
                  nixosSystem = inputs.nixpkgs.lib.nixosSystem;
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
