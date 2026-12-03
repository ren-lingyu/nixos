{ }: final_: prev_: {
  editor = final_.callFeature "editor" {
    nixosModule = { config, lib, ... }: {
      imports = [ ./os ];
      config = lib.mkIf config.self.features.editor.enable {
        nixpkgs.overlays = [ final_.inputs.overlays.editor ];
      };
    };
    homeModule = {
      imports = [
        final_.inputs.homeModules.nixvim
        ./hm
      ];
    };
  };
}
