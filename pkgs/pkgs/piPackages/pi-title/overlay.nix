{ extraArgs }: final_: prev_: {
  pi-title = final_.callPackage ./package.nix { src = extraArgs.sources.pi-extensions; };
}
