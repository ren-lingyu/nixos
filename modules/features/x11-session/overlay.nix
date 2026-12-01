{ }: final_: prev_: {
  x11-session = final_.callFeature "x11-session" {
    nixosModule = ./os;
    homeModule = ./hm;
  };
}
