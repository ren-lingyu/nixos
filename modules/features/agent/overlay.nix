{ }: final_: prev_: {
  agent = final_.callFeature "agent" {
    nixosModule = {
      imports = [
        final_.inputs.nixosModules.openclaw
        ./os
      ];
      nixpkgs.overlays = [ final_.inputs.overlays.openclaw ];
    };
    homeModule = ./hm;
  };
}
