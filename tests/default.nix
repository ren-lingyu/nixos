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
    hostNetworkFixture = import ./fixtures/host-network/network.nix {
      inherit lib;
      hosts = llib.hosts;
    };
    evaluateBase = import ./fixtures/host-network/evaluate-base.nix {
      inherit (resources) base;
      inherit (resources.inputs) nixosSystem;
      inherit (llib.modules) callHost;
      inherit (llib)
        hosts
        identity
        secrets
        types
        ;
    };
    nixosSystem = resources.inputs.nixosSystem;
    inherit (pkgs) runCommand;
    llibHosts = llib.hosts;
    llibIdentity = llib.identity;
    llibModules = llib.modules;
    llibSecrets = llib.secrets;
    llibTypes = llib.types;
  };
}
