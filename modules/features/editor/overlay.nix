{ }: final_: prev_: {
  editor = final_.callFeature "editor" {
    nixosModule = {
      imports = [ ./os ];
      nixpkgs.overlays = [ final_.inputs.overlays.editor ];
    };
    homeModule = {
      imports = [
        final_.inputs.homeModules.nixvim
        ./hm
      ];
    };
  };
}
