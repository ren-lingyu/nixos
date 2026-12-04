{ lib }: {
  modules = import ./modules { inherit lib; };
  types = import ./types { inherit lib; };
}
