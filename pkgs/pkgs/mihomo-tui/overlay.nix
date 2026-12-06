{ }: final_: prev_: {
  mihomo-tui = final_.callPackage ./package.nix { upstream = prev_.mihomo-tui; };
}
