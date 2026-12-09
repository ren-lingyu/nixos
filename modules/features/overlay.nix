{ extraArgs, descendantOverlay }: final_: prev_: {
  features = extraArgs.lib.makeScope final_.newScope (
    extraArgs.lib.extends descendantOverlay (_: {
      inherit (extraArgs.llib.modules) callFeature;
      inputs = {
        overlays = { inherit (final_.inputs.overlays) editor niri openclaw; };
        nixosModules = { inherit (final_.inputs.nixosModules) openclaw; };
        homeModules = { inherit (final_.inputs.homeModules) niri nixvim; };
      };
    })
  );
}
