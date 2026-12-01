{
  lib,
  runCommand,
  types,
  resources,
  featureTestPackages,
}:
let
  fixture = resources.overrideScope (
    final_: prev_: {
      inputs = {
        inherit (prev_.inputs) overlays nixosModules;
        homeModules = {
          nixvim = { };
          niri = { };
        };
      };
    }
  );
  selectModules =
    side:
    lib.mapAttrs (_: feature: feature.${side}) (
      lib.filterAttrs (_: value: builtins.isAttrs value && builtins.hasAttr side value) fixture.features
    );
  nixosModules = selectModules "nixosModule";
  homeModules = selectModules "homeModule";
  attrsOption = lib.mkOption {
    type = lib.types.attrsOf lib.types.anything;
    default = { };
  };
  desktopProgramOptions = {
    enable = lib.mkEnableOption "fixture program";
    package = lib.mkOption {
      type = lib.types.nullOr lib.types.package;
      default = null;
    };
    settings = attrsOption;
  };
  nativeOptions.options =
    lib.genAttrs [
      "age"
      "environment"
      "fonts"
      "gtk"
      "home"
      "nixpkgs"
      "qt"
      "services"
      "systemd"
      "users"
      "wayland"
      "xdg"
    ] (_: attrsOption)
    // {
      base.monitors = lib.mkOption {
        type = types.monitors;
        default."eDP-1" = {
          role = "default";
          mode = {
            width = 1920;
            height = 1080;
          };
        };
      };
      programs =
        lib.genAttrs [
          "alacritty"
          "bash"
          "btop"
          "clash-verge"
          "codex"
          "emacs"
          "fuzzel"
          "github-copilot-cli"
          "kitty"
          "libreoffice"
          "mpv"
          "nixvim"
          "obs-studio"
          "onlyoffice"
          "pi-coding-agent"
          "rofi"
          "starship"
          "sway"
          "swaylock"
          "throne"
          "vim"
          "waybar"
          "wayfile"
          "yazi"
          "zsh"
        ] (_: attrsOption)
        // {
          niri = desktopProgramOptions;
          noctalia = desktopProgramOptions // {
            recommendedServices = attrsOption;
            systemd = attrsOption;
          };
        };
      assertions = lib.mkOption {
        type = lib.types.listOf lib.types.attrs;
        default = [ ];
      };
    };
  # Supply a native configuration surface and inspect contributions, independently of root delivery.
  evaluate =
    modules: osConfig: packages:
    (lib.evalModules {
      specialArgs = {
        inherit osConfig;
        llib = { inherit types; };
        pkgs = packages;
      };
      modules = [ nativeOptions ] ++ modules;
    }).config;
  unusedSystem = throw "A disabled Feature must not read the system configuration";
  unusedPackages = throw "A disabled Feature must not read pkgs";
  contributions = config: builtins.removeAttrs config [ "features" ];
  empty = contributions (evaluate [ ] unusedSystem unusedPackages);
  disabled =
    name: module:
    let
      config = evaluate [ module ] unusedSystem unusedPackages;
    in
    lib.assertMsg (
      config.features.${name}.enable == false && contributions config == empty
    ) "Imported Feature ${name} must default to false and contribute no configuration.";
  editorSystem = evaluate [
    nixosModules.editor
    { features.editor.enable = true; }
  ] unusedSystem unusedPackages;
  existingDesktop = {
    programs.niri.enable = true;
    programs.noctalia.enable = true;
  };
  disabledDesktop = evaluate [
    homeModules.niri
    existingDesktop
    {
      features.niri.niri.enable = true;
      features.niri.noctalia.enable = true;
      features.niri.waybar.enable = true;
    }
  ] unusedSystem unusedPackages;
  disabledAgent = evaluate [
    homeModules.agent
    { features.agent.pi.providers.deepseek.enable = true; }
  ] unusedSystem unusedPackages;
  disabledFileManager = evaluate [
    homeModules.file-manager
    {
      features.file-manager.fileChooser.enable = true;
      features.file-manager.wayfile.enable = true;
    }
  ] unusedSystem unusedPackages;
  systemShell = evaluate [
    nixosModules.shell
    { programs.zsh.enable = true; }
  ] unusedSystem featureTestPackages;
  shellModules = [
    homeModules.shell
    { features.shell.enable = true; }
  ];
  homeShell = evaluate shellModules systemShell featureTestPackages;
  missingShell = evaluate shellModules { } unusedPackages;
  disabledNiriSystem = evaluate [
    nixosModules.niri
    { features.niri.niri.enable = true; }
  ] unusedSystem unusedPackages;
  fixtureNiri = runCommand "fixture-niri" { } "touch $out";
  inactiveNiriSystem = evaluate [
    nixosModules.niri
    {
      features.niri = {
        enable = true;
        noctalia.enable = false;
      };
    }
  ] unusedSystem { niri = fixtureNiri; };
  inactiveNiriHome =
    evaluate
      [
        homeModules.niri
        {
          features.niri = {
            enable = true;
            noctalia.enable = false;
            waybar.enable = false;
          };
          xdg.terminal-exec.enable = false;
          wayland.systemd.target = "graphical-session.target";
        }
      ]
      inactiveNiriSystem
      (
        lib.genAttrs [
          "adwaita-icon-theme"
          "wl-clipboard"
          "xdg-desktop-portal-gtk"
          "fuzzel"
          "swaylock-effects"
          "mako"
          "polkit_gnome"
          "cliphist"
          "clipse"
        ] (_: fixtureNiri)
      );
  activeNiriSystem =
    evaluate
      [
        nixosModules.niri
        {
          features.niri = {
            enable = true;
            niri.enable = true;
            noctalia.enable = false;
          };
        }
      ]
      unusedSystem
      {
        niri = fixtureNiri;
        xwayland-satellite = fixtureNiri;
      };
  activeNiriHome = evaluate [
    homeModules.niri
    {
      features.niri.enable = true;
      features.niri.niri.enable = true;
      features.niri.waybar.enable = false;
    }
  ] activeNiriSystem unusedPackages;
  niriSystemDefault = evaluate [
    nixosModules.niri
    { features.niri.enable = true; }
  ] unusedSystem unusedPackages;
  niriHomeDefault =
    noctalia:
    evaluate
      [
        homeModules.niri
        { features.niri.enable = true; }
      ]
      (
        inactiveNiriSystem
        // {
          features.niri = {
            enable = true;
            noctalia.enable = noctalia;
          };
        }
      )
      unusedPackages;
  fileManagerDefault = evaluate [
    nixosModules.file-manager
    { features.file-manager.enable = true; }
  ] unusedSystem unusedPackages;
  agentAssertions =
    extra:
    (evaluate (
      [
        homeModules.agent
        { features.agent.enable = true; }
      ]
      ++ extra
    ) unusedSystem unusedPackages).assertions;
in
assert builtins.all (value: value) (lib.mapAttrsToList disabled nixosModules);
assert builtins.all (value: value) (lib.mapAttrsToList disabled homeModules);
assert builtins.length editorSystem.nixpkgs.overlays == 1;
assert
  contributions disabledDesktop
  == contributions (evaluate [ existingDesktop ] unusedSystem unusedPackages);
assert contributions disabledAgent == empty;
assert contributions disabledFileManager == empty;
assert !systemShell.features.shell.enable;
assert homeShell.programs.zsh.enable;
assert homeShell.programs.zsh.package == systemShell.features.shell.zsh.package;
assert !(builtins.head missingShell.assertions).assertion;
assert missingShell.programs == empty.programs;
assert contributions disabledNiriSystem == empty;
assert !inactiveNiriSystem.features.niri.niri.enable;
assert !inactiveNiriHome.features.niri.niri.enable;
assert !inactiveNiriSystem.programs.niri.enable;
assert !inactiveNiriSystem.services.desktopManager.gnome.enable;
assert !(inactiveNiriSystem.environment ? systemPackages);
assert !inactiveNiriHome.programs.niri.enable;
assert inactiveNiriHome.programs.niri.package == inactiveNiriSystem.programs.niri.package;
assert inactiveNiriHome.programs.niri.settings == { };
assert
  inactiveNiriHome.home.packages == [
    fixtureNiri
    fixtureNiri
  ];
assert inactiveNiriHome.xdg.portal.enable;
assert !(inactiveNiriHome.services.swayidle.enable or false);
assert builtins.all (entry: entry.assertion) inactiveNiriHome.assertions;
assert activeNiriSystem.programs.niri.enable;
assert activeNiriSystem.programs.niri.package == fixtureNiri;
assert activeNiriHome.programs.niri.enable;
assert activeNiriHome.programs.niri.package == activeNiriSystem.programs.niri.package;
assert !niriSystemDefault.features.niri.niri.enable;
assert niriSystemDefault.features.niri.noctalia.enable;
assert !(niriHomeDefault true).features.niri.niri.enable;
assert (niriHomeDefault true).features.niri.noctalia.enable;
assert !(niriHomeDefault true).features.niri.waybar.enable;
assert (niriHomeDefault false).features.niri.waybar.enable;
assert fileManagerDefault.features.file-manager.fileChooser.enable;
assert builtins.all (entry: entry.assertion) (agentAssertions [ ]);
assert builtins.all (entry: entry.assertion) (agentAssertions [
  {
    features.agent.pi.providers.deepseek = {
      enable = true;
      apiKeyFile = "/mock/agent-key";
    };
  }
]);
assert
  !(builtins.all (entry: entry.assertion) (agentAssertions [
    { features.agent.pi.providers.deepseek.enable = true; }
  ]));
runCommand "native-feature-enables" { } "touch $out"
