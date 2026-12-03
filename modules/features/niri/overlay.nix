{ }: final_: prev_: {
  niri = final_.callFeature "niri" {
    nixosModule = { config, lib, ... }: {
      imports = [ ./os ];
      config = lib.mkIf config.self.features.niri.enable {
        nixpkgs.overlays = [ final_.inputs.overlays.niri ];
      };
    };
    homeModule = {
      imports = [
        final_.inputs.homeModules.niri
        ./hm
      ];
    };
  };
}
