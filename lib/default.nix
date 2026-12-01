{ lib }: rec {
  hosts = import ./hosts.nix { inherit lib; };
  identity = import ./identity.nix;
  modules = import ./modules.nix {
    inherit lib;
    inherit (secrets) validateTree;
  };
  secrets = import ./secrets.nix { inherit lib; };
  types = import ./types.nix { inherit lib; };
}
