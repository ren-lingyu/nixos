{ extraArgs }: final_: unused_prev_: {
  pi-title = final_.callPackage ./package.nix { src = extraArgs.sources.pi-extensions; };
}
