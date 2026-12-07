{
  lib,
  identities,
  secretTree,
}:
lib.types.submodule {
  options = {
    name = lib.mkOption {
      type = lib.types.nonEmptyStr;
      description = "Name of this User resource.";
    };

    identity = lib.mkOption {
      type = lib.types.submodule {
        options = {
          keys = {
            age = lib.mkOption {
              type = lib.types.nullOr identities.age;
              default = null;
              description = "Age identity of this User.";
            };
            ssh = lib.mkOption {
              type = lib.types.nullOr identities.ssh;
              default = null;
              description = "SSH identity of this User.";
            };
          };
        };
      };
      default = { };
      description = "Static identity declaration for this User.";
    };

    secrets = lib.mkOption {
      type = secretTree;
      default = { };
      description = "Tree of encrypted secret declarations for this User.";
    };
  };
}
