{ }: final_: prev_: {
  nixos = final_.callClosure ./thinkbook.nix;
  nixos-matebook = final_.callClosure ./matebook.nix;
}
