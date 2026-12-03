{ extraArgs, descendantOverlay }:
final_: prev_:
let
  inherit (extraArgs) lib llib;
  # These facts are consumed by WireGuard and SSH target construction. They
  # do not include the system instances or depend on native module evaluation.
  registry = lib.mapAttrs (_: host: host.facts) (
    lib.filterAttrs (_: value: builtins.isAttrs value && value ? facts) final_.hosts
  );
  networks = llib.hosts.mkWireGuardNetworkData { registry = final_.hostRegistry; };
  numbers = map (host: host.number) (lib.attrValues registry);
in
{
  hosts = lib.makeScope final_.newScope (
    lib.extends descendantOverlay (_: {
      inputs = {
        nixosModules = {
          inherit (final_.inputs.nixosModules)
            disko
            nix-flatpak
            nixos-wsl
            nixvirt
            ;
        };
      };
      callHost = llib.modules.callHost {
        inherit (final_) base;
        mkHostNetworkModule = llib.hosts.mkHostNetworkModule {
          registry = final_.hostRegistry;
          inherit networks;
          topology = final_.hostTopology;
        };
      };
    })
  );
  hostRegistry =
    assert lib.assertMsg (
      lib.length numbers == lib.length (lib.unique numbers)
    ) "Host numbers must be globally unique.";
    registry;
  hostTopology = llib.hosts.mkWireGuardTopology networks;
}
