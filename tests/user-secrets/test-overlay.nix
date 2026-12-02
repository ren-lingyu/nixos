{ }: final_: prev_: {
  user-secrets = final_.callPackage ./test.nix {
    inherit (final_.resources) base;
    constructors = final_.llibModules;
    hosts = final_.llibHosts;
    secrets = final_.llibSecrets;
    identity = final_.llibIdentity;
    types = final_.llibTypes;
  };
}
