{
  lib,
  pkgs,
  llib,
  resources,
}:
llib.tests.mkChecks {
  root = ./.;
  overlayFile = "test-overlay.nix";
  separator = "-";
  args = {
    inherit lib resources;
    nixosSystem = resources.inputs.nixosSystem;
    featureTestPackages = {
      inherit (pkgs)
        bashInteractive
        zsh
        antidote
        starship
        ;
    };
    inherit (pkgs) runCommand;
    llibHosts = llib.hosts;
    llibIdentity = llib.identity;
    llibModules = llib.modules;
    llibSecrets = llib.secrets;
    llibTypes = llib.types;
  };
}
