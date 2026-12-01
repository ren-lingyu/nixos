{
  lib,
  llib,
  inputs,
  specialArgs ? { },
}:
lib.makeScope lib.callPackageWith (
  lib.extends
    (lib.composeManyExtensions (
      lib.attrValues (
        llib.mkOverlays {
          root = ./.;
          overlayFile = "overlay.nix";
          extraArgs = { inherit lib llib specialArgs; };
        }
      )
    ))
    (_: {
      inherit inputs;
    })
)
