{
  lib,
  pkgs,
  llib,
  resources,
  nixosSystem,
}:
llib.tests.mkChecks {
  root = ./.;
  overlayFile = "test-overlay.nix";
  separator = "-";
  args = {
    inherit lib resources nixosSystem;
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
