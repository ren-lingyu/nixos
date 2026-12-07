{ lib, ... }: {
  options = {
    self.secrets = lib.mkOption {
      type = lib.types.attrsOf lib.types.raw;
      readOnly = true;
      description = "Tree of secrets delivered to the Account; each leaf exposes only its OS agenix runtime path.";
    };
  };
}
