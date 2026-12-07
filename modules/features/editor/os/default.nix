{ lib, ... }: {
  options = {
    self.features.editor.enable = lib.mkEnableOption "System editor package integration";
  };
}
