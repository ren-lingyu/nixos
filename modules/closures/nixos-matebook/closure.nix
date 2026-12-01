{
  hosts,
  users,
  features,
}:
hosts.matebook {
  features = {
    agent = features.agent { };
    editor = features.editor { };
    file-manager = features.file-manager { fileChooser.enable = true; };
    font = features.font { };
    greeter = features.greeter { };
    niri = features.niri {
      niri.enable = true;
      noctalia.enable = true;
    };
    proxy = features.proxy { clash-verge.enable = true; };
    shell = features.shell { };
  };

  users."1000" = users.lingyu {
    username = "lingyu";
    features = {
      agent = features.agent {
        pi.enable = true;
        codex.enable = true;
        copilot.enable = true;
      };
      diagnostics = features.diagnostics { };
      editor = features.editor (
        { pkgs, ... }: {
          defaultEditor = "neovim";
          neovim.enable = true;
          emacs.enable = true;
          emacs.programs.package = pkgs.emacs-pgtk;
          emacs.services.package = pkgs.emarccs-pgtk;
        }
      );
      file-manager = features.file-manager { wayfile.enable = false; };
      font = features.font { };
      niri = features.niri {
        niri.enable = true;
        waybar.enable = false;
      };
      shell = features.shell { };
      terminal = features.terminal { };
    };
  };
}
