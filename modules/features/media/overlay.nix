{ }: final_: prev_: {
  media = final_.callFeature "media" {
    nixosModule = ./os;
    homeModule = ./hm;
  };
}
