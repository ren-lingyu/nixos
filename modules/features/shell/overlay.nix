{ }: final_: prev_: {
  shell = final_.callFeature "shell" {
    nixosModule = ./os;
    homeModule = ./hm;
  };
}
