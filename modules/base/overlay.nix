{ extraArgs }: final_: prev_: {
  base =
    extraArgs.lib.makeOverridable
      (
        {
          nixosModule,
          homeModule,
          mkAccountSecretsModule,
        }:
        {
          inherit nixosModule homeModule mkAccountSecretsModule;
        }
      )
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
        mkAccountSecretsModule = import ./os/secrets.nix { inherit (extraArgs) lib llib; };

        homeModule = {
          imports = [ ./hm ];
          _module.args.llib = extraArgs.llib;
        };
      };
}
