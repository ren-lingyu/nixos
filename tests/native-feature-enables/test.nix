{
  lib,
  runCommand,
  types,
  resources,
}:
let
  fixture = resources.features.overrideScope (
    _: _: {
      inputs = {
        overlays = {
          editor = _: _: { };
          niri = _: _: { };
        };
        homeModules = {
          nixvim = { };
          niri = { };
        };
      };
    }
  );
  testedFeatures = lib.getAttrs [ "agent" "editor" "file-manager" "niri" "shell" ] fixture;
  nixosModules = lib.mapAttrs (_: feature: feature.nixosModule) testedFeatures;
  homeModules = lib.mapAttrs (_: feature: feature.homeModule) testedFeatures;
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
      self.host.monitors = lib.mkOption {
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
  contributions = config: config // { self = builtins.removeAttrs config.self [ "features" ]; };
  empty = contributions (evaluate [ ] unusedSystem unusedPackages);
  disabled =
    name: module:
    let
      config = evaluate [ module ] unusedSystem unusedPackages;
    in
    lib.assertMsg (
      config.self.features.${name}.enable == false && contributions config == empty
    ) "Imported Feature ${name} must default to false and contribute no configuration.";
  existingDesktop = {
    programs.niri.enable = true;
    programs.noctalia.enable = true;
  };
  disabledDesktop = evaluate [
    homeModules.niri
    existingDesktop
    {
      self.features.niri.niri.enable = true;
      self.features.niri.noctalia.enable = true;
      self.features.niri.waybar.enable = true;
    }
  ] unusedSystem unusedPackages;
  disabledAgent = evaluate [
    homeModules.agent
    { self.features.agent.pi.providers.deepseek.enable = true; }
  ] unusedSystem unusedPackages;
  disabledFileManager = evaluate [
    homeModules.file-manager
    {
      self.features.file-manager.fileChooser.enable = true;
      self.features.file-manager.wayfile.enable = true;
    }
  ] unusedSystem unusedPackages;
  shellPackages = lib.genAttrs [ "bashInteractive" "zsh" "antidote" "starship" ] (
    name: runCommand "fixture-${name}" { } "touch $out"
  );
  systemShell = evaluate [
    nixosModules.shell
    { programs.zsh.enable = true; }
  ] unusedSystem shellPackages;
  shellModules = [
    homeModules.shell
    { self.features.shell.enable = true; }
  ];
  homeShell = evaluate shellModules systemShell shellPackages;
  missingShell = evaluate shellModules { } unusedPackages;
  disabledNiriSystem = evaluate [
    nixosModules.niri
    { self.features.niri.niri.enable = true; }
  ] unusedSystem unusedPackages;
  inactiveNiriPackage = runCommand "fixture-inactive-niri" { } "touch $out";
  activeNiriPackage = runCommand "fixture-active-niri" { } "touch $out";
  desktopPackage = runCommand "fixture-desktop-package" { } "touch $out";
  inactiveNiriSystem = evaluate [
    nixosModules.niri
    {
      self.features.niri = {
        enable = true;
        noctalia.enable = false;
      };
    }
  ] unusedSystem unusedPackages;
  inactiveNiriHome =
    evaluate
      [
        homeModules.niri
        {
          self.features.niri = {
            enable = true;
            noctalia.enable = false;
            waybar.enable = false;
          };
          xdg.terminal-exec.enable = false;
          wayland.systemd.target = "graphical-session.target";
        }
      ]
      { programs.niri.package = inactiveNiriPackage; }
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
        ] (_: desktopPackage)
      );
  activeNiriSystem = evaluate [
    nixosModules.niri
    {
      self.features.niri = {
        enable = true;
        niri.enable = true;
        noctalia.enable = false;
      };
    }
  ] unusedSystem unusedPackages;
  activeNiriHome = evaluate [
    homeModules.niri
    {
      self.features.niri.enable = true;
      self.features.niri.niri.enable = true;
      self.features.niri.waybar.enable = false;
    }
  ] { programs.niri.package = activeNiriPackage; } unusedPackages;
  niriSystemDefault = evaluate [
    nixosModules.niri
    { self.features.niri.enable = true; }
  ] unusedSystem unusedPackages;
  niriHomeDefault =
    noctalia:
    evaluate
      [
        homeModules.niri
        { self.features.niri.enable = true; }
      ]
      {
        self.features.niri = {
          enable = true;
          noctalia.enable = noctalia;
        };
      }
      unusedPackages;
  fileManagerDefault = evaluate [
    nixosModules.file-manager
    { self.features.file-manager.enable = true; }
  ] unusedSystem unusedPackages;
  agentAssertions =
    extra:
    (evaluate (
      [
        homeModules.agent
        { self.features.agent.enable = true; }
      ]
      ++ extra
    ) unusedSystem unusedPackages).assertions;
in
assert builtins.all (value: value) (lib.mapAttrsToList disabled nixosModules);
assert builtins.all (value: value) (lib.mapAttrsToList disabled homeModules);
assert
  contributions disabledDesktop
  == contributions (evaluate [ existingDesktop ] unusedSystem unusedPackages);
assert contributions disabledAgent == empty;
assert contributions disabledFileManager == empty;
assert !systemShell.self.features.shell.enable;
assert homeShell.programs.zsh.enable;
assert homeShell.programs.zsh.package == systemShell.self.features.shell.zsh.package;
assert !(builtins.head missingShell.assertions).assertion;
assert missingShell.programs == empty.programs;
assert contributions disabledNiriSystem == empty;
assert !inactiveNiriSystem.self.features.niri.niri.enable;
assert !inactiveNiriHome.self.features.niri.niri.enable;
assert !inactiveNiriSystem.programs.niri.enable;
assert !inactiveNiriSystem.services.desktopManager.gnome.enable;
assert !(inactiveNiriSystem.environment ? systemPackages);
assert !inactiveNiriHome.programs.niri.enable;
assert inactiveNiriHome.programs.niri.package == inactiveNiriPackage;
assert inactiveNiriHome.programs.niri.settings == { };
assert
  inactiveNiriHome.home.packages == [
    desktopPackage
    desktopPackage
  ];
assert inactiveNiriHome.xdg.portal.enable;
assert !(inactiveNiriHome.services.swayidle.enable or false);
assert builtins.all (entry: entry.assertion) inactiveNiriHome.assertions;
assert activeNiriSystem.programs.niri.enable;
assert activeNiriHome.programs.niri.enable;
assert activeNiriHome.programs.niri.package == activeNiriPackage;
assert !niriSystemDefault.self.features.niri.niri.enable;
assert niriSystemDefault.self.features.niri.noctalia.enable;
assert !(niriHomeDefault true).self.features.niri.niri.enable;
assert (niriHomeDefault true).self.features.niri.noctalia.enable;
assert !(niriHomeDefault true).self.features.niri.waybar.enable;
assert (niriHomeDefault false).self.features.niri.waybar.enable;
assert fileManagerDefault.self.features.file-manager.fileChooser.enable;
assert builtins.all (entry: entry.assertion) (agentAssertions [ ]);
assert builtins.all (entry: entry.assertion) (agentAssertions [
  {
    self.features.agent.pi.providers.deepseek = {
      enable = true;
      apiKeyFile = "/mock/agent-key";
    };
  }
]);
assert
  !(builtins.all (entry: entry.assertion) (agentAssertions [
    { self.features.agent.pi.providers.deepseek.enable = true; }
  ]));
runCommand "native-feature-enables" { } "touch $out"
