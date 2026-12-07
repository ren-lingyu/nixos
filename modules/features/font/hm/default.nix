{
  osConfig,
  config,
  lib,
  ...
}:
{
  options = {
    self.features.font.enable = lib.mkEnableOption "Home Manager font configuration";
  };

  config = lib.mkIf config.self.features.font.enable {
    fonts.fontconfig = {
      enable = true;
      defaultFonts = osConfig.fonts.fontconfig.defaultFonts;
    };
  };
}
