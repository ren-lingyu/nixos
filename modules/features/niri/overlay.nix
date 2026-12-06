{ }: final_: prev_: {
  niri = final_.callFeature "niri" {
    nixosModule = {
      imports = [ ./os ];
      nixpkgs.overlays = [ final_.inputs.overlays.niri ];
    };
    homeModule = {
      imports = [
        final_.inputs.homeModules.niri
        ./hm
      ];
    };
  };
}
