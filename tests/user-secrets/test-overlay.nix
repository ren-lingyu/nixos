{ }: final_: prev_: {
  user-secrets = final_.callPackage ./test.nix {
    inherit (final_.resources) base;
    constructors = final_.llibModules;
    secrets = final_.llibSecrets;
    identity = final_.llibIdentity;
  };
}
