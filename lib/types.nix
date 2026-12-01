{ lib }: rec {
  monitor = import ./monitor-type.nix { inherit lib; };
  monitors = lib.types.attrsOf monitor;

  defaultEditor = lib.types.nullOr (
    lib.types.enum [
      "vim"
      "neovim"
      "emacs"
    ]
  );
}
