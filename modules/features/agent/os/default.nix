{ config, lib, ... }: {
  options = {
    self.features.agent.enable = lib.mkEnableOption "system agent tools";
  };

  config = lib.mkIf config.self.features.agent.enable {
    environment.pathsToLink = [ "/share/skills" ];
  };
}
