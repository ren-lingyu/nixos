{ }: final_: prev_: {
  nixos-aliyun = final_.callClosure ./aliyun.nix;
  nixos-spaceship = final_.callClosure ./spaceship.nix;
}
