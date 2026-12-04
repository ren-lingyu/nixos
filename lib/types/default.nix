{ lib }: rec {
  monitor = import ./monitor.nix { inherit lib; };
  monitors = lib.types.attrsOf monitor;

  host = import ./host.nix { inherit lib monitors identities; };
  user = import ./user.nix { inherit lib identities secretTree; };
  secretTree = import ./secret-tree.nix { inherit lib; };

  identities = {
    age = lib.types.submodule {
      options = {
        public = {
          key = lib.mkOption {
            type = lib.types.nullOr lib.types.nonEmptyStr;
            default = null;
            description = "Public age key material.";
          };
          path = lib.mkOption {
            type = lib.types.nullOr lib.types.nonEmptyStr;
            default = null;
            description = "Runtime path of the public age key.";
          };
        };
        private = {
          key = lib.mkOption {
            type = lib.types.nullOr (lib.types.either lib.types.path lib.types.nonEmptyStr);
            default = null;
            description = builtins.concatStringsSep "\n" [
              "Private age key material."
              "Path values point to a repository file; string values contain key material inline."
              "Stored private key material should be encrypted."
            ];
          };
          path = lib.mkOption {
            type = lib.types.nullOr lib.types.nonEmptyStr;
            default = null;
            description = "Runtime path of the private age key.";
          };
        };
      };
    };

    ssh = lib.types.submodule {
      options = {
        type = lib.mkOption {
          type = lib.types.nonEmptyStr;
          description = "SSH key type.";
        };
        public = {
          key = lib.mkOption {
            type = lib.types.nullOr lib.types.nonEmptyStr;
            default = null;
            description = "Public ssh key material.";
          };
          ageRecipient = lib.mkOption {
            type = lib.types.nullOr lib.types.nonEmptyStr;
            default = null;
            description = "Age recipient derived from the SSH public key.";
          };
          path = lib.mkOption {
            type = lib.types.nullOr lib.types.nonEmptyStr;
            default = null;
            description = "Runtime path of the public ssh key.";
          };
        };
        private = {
          key = lib.mkOption {
            type = lib.types.nullOr (lib.types.either lib.types.path lib.types.nonEmptyStr);
            default = null;
            description = builtins.concatStringsSep "\n" [
              "Private ssh key material."
              "Path values point to a repository file; string values contain key material inline."
              "Stored private key material should be encrypted."
            ];
          };
          path = lib.mkOption {
            type = lib.types.nullOr lib.types.nonEmptyStr;
            default = null;
            description = "Runtime path of the private ssh key.";
          };
        };
      };
    };
  };

  defaultEditor = lib.types.nullOr (
    lib.types.enum [
      "vim"
      "neovim"
      "emacs"
    ]
  );
}
