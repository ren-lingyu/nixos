{ }: final_: prev_: { base-ssh = final_.callPackage ./test.nix { hosts = final_.llibHosts; }; }
