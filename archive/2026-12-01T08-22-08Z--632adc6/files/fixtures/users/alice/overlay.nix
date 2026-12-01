{ }: final_: prev_: {
  alice = final_.callPackage ({ callUser, hosts }: callUser "alice" {
    identity.label = hosts.alpha.facts.label;
    secrets.demo.rekeyFile = ./overlay.nix;
    featureModules.agent = { config, ... }: {
      features.agent.provider = config.secrets.demo.path;
    };
  }) { };
}
