{ }: final_: prev_: {
  file-manager = final_.callFeature "file-manager" {
    nixosModule = ./os;
    homeModule = ./hm;
  };
}
