{ }: final_: prev_: {
  base-caddy-firewall = final_.callPackage ./test.nix {
    caddyModule = final_.resources.workloads.caddy.nixosModule;
  };
}
