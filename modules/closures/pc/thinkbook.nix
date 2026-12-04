{
  hosts,
  users,
  features,
  workloads,
  data,
}:
hosts.thinkbook {
  features = {
    agent = features.agent { };
    editor = features.editor { };
    file-manager = features.file-manager { fileChooser.enable = true; };
    font = features.font { };
    greeter = features.greeter { };
    media = features.media { };
    niri = features.niri {
      niri.enable = true;
      noctalia.enable = true;
    };
    proxy = features.proxy {
      clash-verge.enable = true;
      throne.enable = true;
    };
    shell = features.shell { };
    texlive = features.texlive { };
    x11-session = features.x11-session { };
  };

  workloads.wbo = workloads.wbo {
    ip = data.networks.wireguard.aliyun.nodes.thinkbook;
    port = 18000;
    networkInterface = data.networks.wireguard.aliyun.name;
    allowedSourceIp = data.networks.wireguard.aliyun.nodes.aliyun;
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
          lem = {
            enable = true;
            package = pkgs.lem-webview;
          };
        }
      );
      file-manager = features.file-manager { };
      font = features.font { };
      media = features.media { };
      niri = features.niri {
        niri.enable = true;
        waybar.enable = false;
      };
      office = features.office { };
      shell = features.shell { };
      terminal = features.terminal { };
      x11-session = features.x11-session { };
    };
  };
}
