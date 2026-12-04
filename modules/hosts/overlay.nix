{ extraArgs, descendantOverlay }:
final_: prev_:
let
  inherit (extraArgs) lib llib;
  # These facts are consumed by WireGuard and SSH target construction. They
  # do not include the system instances or depend on native module evaluation.
  hostFacts = lib.mapAttrs (_: host: host.facts) (
    lib.filterAttrs (_: value: builtins.isAttrs value && value ? facts) final_.hosts
  );
  wireguardNetworkData = llib.modules.hosts.mkWireGuardNetworkData { registry = final_.data.hosts; };
  numbers = map (host: host.number) (lib.attrValues hostFacts);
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
        mkHostNetworkModule = llib.modules.hosts.mkHostNetworkModule {
          registry = final_.data.hosts;
          networks = wireguardNetworkData;
          topology = final_.data.networks.wireguard;
        };
      };
    })
  );
  data.hosts =
    assert builtins.deepSeq hostFacts true;
    assert lib.assertMsg (
      lib.length numbers == lib.length (lib.unique numbers)
    ) "Host numbers must be globally unique.";
    hostFacts;
  data.networks.wireguard = llib.modules.hosts.mkWireGuardTopology wireguardNetworkData;
}
