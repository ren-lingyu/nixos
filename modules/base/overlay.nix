{ extraArgs }: final_: prev_: {
  base =
    extraArgs.lib.makeOverridable ({ nixosModule, homeModule }: { inherit nixosModule homeModule; })
      {
        nixosModule = {
          _module.args.llib = extraArgs.llib;
          imports = [
            final_.inputs.nixosModules.home-manager
            final_.inputs.nixosModules.agenix
            final_.inputs.nixosModules.agenix-rekey
            final_.inputs.nixosModules.local
            ./os
          ];
          nixpkgs.overlays = [ final_.inputs.overlays.share ];
          home-manager.sharedModules = [ final_.inputs.homeModules.local ];
        };
        homeModule = {
          imports = [ ./hm ];
          _module.args.llib = extraArgs.llib;
        };
      };
}
