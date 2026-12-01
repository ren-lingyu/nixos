{ }: final_: prev_: {
  configurations = final_.callPackage ./test.nix {
    constructors = final_.llibModules;
    hosts = final_.llibHosts;
  };
}
