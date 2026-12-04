{
  lib,
  pkgs,
  llib,
  nixosConfigurations,
  resources,
}:
llib.tests.mkChecks {
  root = ./.;
  overlayFile = "test-overlay.nix";
  separator = "-";
  args = {
    inherit lib nixosConfigurations resources;
    hostNetworkFixture = import ./fixtures/host-network/network.nix {
      inherit lib;
      hosts = llib.modules.hosts;
    };
    evaluateBase = import ./fixtures/host-network/evaluate-base.nix {
      inherit (resources) base;
      inherit (resources.inputs) nixosSystem;
      inherit (llib.modules) callHost hosts;
    };
    nixosSystem = resources.inputs.nixosSystem;
    inherit (pkgs) runCommand;
    llibHosts = llib.modules.hosts;
    llibModules = llib.modules;
    llibSecrets = llib.modules.secrets;
    llibTypes = llib.types;
  };
}
