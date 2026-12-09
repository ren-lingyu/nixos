{
  hosts,
  users,
  features,
}:
hosts.wsl {
  features = {
    agent = features.agent { };
    editor = features.editor { };
    file-manager = features.file-manager { fileChooser.enable = true; };
    font = features.font { };
    shell = features.shell { };
    texlive = features.texlive { };
  };
  users.primary = users.lingyu {
    username = "lingyu";
    features = {
      agent = features.agent {
        pi.enable = true;
        codex.enable = true;
        copilot.enable = true;
      };
      diagnostics = features.diagnostics { };
      editor = features.editor {
        defaultEditor = "neovim";
        neovim.enable = true;
        emacs.enable = true;
      };
      file-manager = features.file-manager { };
      font = features.font { };
      shell = features.shell { };
      terminal = features.terminal { };
    };
  };
}
