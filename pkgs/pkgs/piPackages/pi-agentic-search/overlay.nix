{ extraArgs }: final_: prev_: {
  pi-agentic-search = final_.callPackage ./package.nix { src = extraArgs.sources.pi-agentic-search; };
}
