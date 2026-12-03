{ }: final_: prev_: {
  host-functions = final_.callPackage ./test.nix {
    inherit (final_.resources) base;
    inherit (final_.llibModules) callHost;
    caddyModule = final_.resources.workloads.caddy.nixosModule;
    hosts = final_.llibHosts;
    identity = final_.llibIdentity;
    secrets = final_.llibSecrets;
    types = final_.llibTypes;
  };
}
