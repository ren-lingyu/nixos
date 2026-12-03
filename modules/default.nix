{
  lib,
  llib,
  inputs,
}:
lib.makeScope lib.callPackageWith (
  lib.extends
    (lib.composeManyExtensions (
      lib.attrValues (
        llib.mkOverlays {
          root = ./.;
          overlayFile = "overlay.nix";
          extraArgs = { inherit lib llib; };
        }
      )
    ))
    (_: {
      inherit inputs;
    })
)
