{ }: final_: prev_: {
  agent = final_.callFeature "agent" {
    nixosModule = ./os;
    homeModule = ./hm;
  };
}
