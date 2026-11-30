{ lib, llib, ... }: {
  options.nixosBuilderArgs.userRegistry = lib.mkOption {
    type = lib.types.attrsOf (
      lib.types.submodule {
        options = {
          identity = lib.mkOption {
            type = lib.types.submodule {
              options.keys = lib.mkOption {
                type = lib.types.submodule {
                  options = {
                    age = lib.mkOption {
                      type = lib.types.nullOr llib.types.identities.age;
                      default = null;
                      description = "Age identity.";
                    };
                    ssh = lib.mkOption {
                      type = lib.types.nullOr llib.types.identities.ssh;
                      default = null;
                      description = "SSH identity.";
                    };
                  };
                };
                default = { };
                description = "Identity keys grouped by key format.";
              };
            };
            internal = true;
            readOnly = true;
            description = "Identity configuration for this User Profile.";
          };
          secrets = lib.mkOption {
            type = llib.secrets.declarationType;
            default = { };
            description = "Secret resources owned by this User Profile.";
          };
        };
      }
    );
  };
}
