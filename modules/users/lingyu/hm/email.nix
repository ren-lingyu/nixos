{
  config,
  osConfig,
  pkgs,
  lib,
  ...
}:
{
  config = {
    assertions = [
      {
        assertion = (lib.attrByPath [ "email" "nku" "path" ] null config.self.secrets) != null;
        message = "The email configuration requires the email.nku secret.";
      }
      {
        assertion = (lib.attrByPath [ "email" "ucas" "path" ] null config.self.secrets) != null;
        message = "The email configuration requires the email.ucas secret.";
      }
    ];

    accounts.email.accounts = {
      "Ren_Lingyu@outlook.com" = {
        # https://support.microsoft.com/office/pop-imap-and-smtp-settings-for-outlook-com-d088b986-291d-42b8-9564-9c414e2aa040

        enable = true;
        primary = true;
        address = "Ren_Lingyu@outlook.com";
        flavor = "outlook.office365.com";
        realName = "Lingyu Ren";
        userName = "Ren_Lingyu@outlook.com";

        aliases = [ "aRen_Coco@outlook.com" ];

        imap = lib.mkForce {
          host = "outlook.office365.com";
          tls = {
            enable = true;
            useStartTls = false;
          };
          port = 993;
          authentication = "xoauth2";
        };

        smtp = lib.mkForce {
          host = "smtp-mail.outlook.com"; # "smtp.outlook.com";
          tls = {
            enable = true;
            useStartTls = true;
          };
          port = 587;
          authentication = "xoauth2";
        };

        signature = {
          showSignature = "append";
          command = null;
          text = builtins.concatStringsSep "\n" [ "Lingyu" ];
          delimiter = builtins.concatStringsSep "\n" [ "--" ];
        };

        thunderbird = {
          # https://support.microsoft.com/en-us/topic/set-up-email-in-mozilla-thunderbird-8-0-f4726a9e-64d3-4494-9260-5762597fd1a6
          enable = config.programs.thunderbird.enable;
          profiles = [ "${config.home.username}" ];
        };
      };

      "REN_LINGYU@thundermail.com" = {
        enable = true;
        primary = false;
        address = "REN_LINGYU@thundermail.com";
        flavor = "plain";
        realName = "Lingyu Ren";
        userName = "REN_LINGYU@thundermail.com";

        aliases = [ ];

        imap = {
          host = "mail.thundermail.com";
          tls = {
            enable = true;
            useStartTls = false;
          };
          port = 993;
          authentication = "plain";
        };

        smtp = {
          host = "mail.thundermail.com";
          tls = {
            enable = true;
            useStartTls = false;
          };
          port = 465;
          authentication = "plain";
        };

        passwordCommand = [
          (lib.getExe' pkgs.coreutils "cat")
          config.self.secrets.email.tb.path
        ];

        signature = {
          showSignature = "append";
          command = null;
          text = builtins.concatStringsSep "\n" [ "Lingyu Ren" ];
          delimiter = builtins.concatStringsSep "\n" [ "--" ];
        };

        thunderbird = {
          enable = config.programs.thunderbird.enable;
          profiles = [ "${config.home.username}" ];

          # Override authentication for Thunderbird (nsMsgAuthMethod::OAuth2 = 10).
          settings = id: {
            "mail.server.server_${id}.authMethod" = 10;
            "mail.smtpserver.smtp_${id}.authMethod" = 10;
          };
        };
      };

      "ah.renn.coco@gmail.com" = {
        enable = true;
        primary = false;
        address = "ah.renn.coco@gmail.com";
        flavor = "gmail.com";
        realName = "Coco Ren";
        userName = "ah.renn.coco@gmail.com";

        aliases = [ ];

        imap = {
          host = "imap.gmail.com";
          tls = {
            enable = true;
            useStartTls = false;
          };
          port = 993;
          authentication = "xoauth2";
        };

        smtp = {
          host = "smtp.gmail.com";
          tls = {
            enable = true;
            useStartTls = false;
          };
          port = 465;
          authentication = "xoauth2";
        };

        signature = {
          showSignature = "append";
          command = null;
          text = builtins.concatStringsSep "\n" [ "aRenCoco" ];
          delimiter = builtins.concatStringsSep "\n" [ "--" ];
        };

        thunderbird = {
          enable = config.programs.thunderbird.enable;
          profiles = [ "${config.home.username}" ];
        };
      };

      "2212413@mail.nankai.edu.cn" = {
        enable = true;
        primary = false;
        address = "2212413@mail.nankai.edu.cn";
        flavor = "plain";
        realName = "Lingyu Ren";
        userName = "2212413@mail.nankai.edu.cn";

        aliases = [ ];

        imap = {
          host = "imapxc.qiye.163.com";
          tls = {
            enable = true;
            useStartTls = false;
          };
          port = 993;
          authentication = "plain";
        };

        smtp = {
          host = "smtpxc.qiye.163.com";
          tls = {
            enable = true;
            useStartTls = false;
          };
          port = 465;
          authentication = "plain";
        };

        signature = {
          showSignature = "append";
          command = null;
          text = builtins.concatStringsSep "\n" [
            "Lingyu Ren"
            "Ph.D. Student, Institute of Physics, Chinese Academy of Sciences, 2026–"
            "B.Sc. in Physics, Nankai University, 2026"
          ];
          delimiter = builtins.concatStringsSep "\n" [ "--" ];
        };

        passwordCommand = [
          (lib.getExe' pkgs.coreutils "cat")
          config.self.secrets.email.nku.path
        ];

        thunderbird = {
          enable = config.programs.thunderbird.enable;
          profiles = [ "${config.home.username}" ];
        };
      };

      "renlingyu26@mails.ucas.ac.cn" = {
        enable = true;
        primary = false;
        address = "renlingyu26@mails.ucas.ac.cn";
        flavor = "plain";
        realName = "Lingyu Ren";
        userName = "renlingyu26@mails.ucas.ac.cn";

        aliases = [ ];

        imap = {
          host = "mail.cstnet.cn";
          tls = {
            enable = true;
            useStartTls = false;
          };
          port = 996;
          authentication = "plain";
        };

        smtp = {
          host = "mail.cstnet.cn";
          tls = {
            enable = true;
            useStartTls = false;
          };
          port = 465;
          authentication = "plain";
        };

        signature = {
          showSignature = "append";
          command = null;
          text = builtins.concatStringsSep "\n" [
            "Lingyu Ren"
            "Ph.D. Student, Institute of Physics, Chinese Academy of Sciences, 2026–"
            "B.Sc. in Physics, Nankai University, 2026"
          ];
          delimiter = builtins.concatStringsSep "\n" [ "--" ];
        };

        passwordCommand = [
          (lib.getExe' pkgs.coreutils "cat")
          config.self.secrets.email.ucas.path
        ];

        thunderbird = {
          enable = config.programs.thunderbird.enable;
          profiles = [ "${config.home.username}" ];
        };
      };
    };

    programs.thunderbird = {
      enable = osConfig.programs.thunderbird.enable;
      package = pkgs.thunderbird;
      nativeMessagingHosts = [ ];
      languagePacks = [
        "zh-CN"
        "en-US"
        "en-GB"
      ];

      settings = {
        "mail.shell.checkDefaultClient" = false;
      };

      profiles = {
        "${config.home.username}" = rec {
          isDefault = true;
          withExternalGnupg = true;
          feedAccounts = lib.genAttrs (builtins.map builtins.toString [
            "Blog"
            "arXiv"
            "Git"
            "Maillist"
          ]) (_: { });
          accountsOrder = builtins.attrNames config.accounts.email.accounts;
          calendarAccountsOrder = accountsOrder;
          search = {
            force = true;
            default = "bing";
            privateDefault = "ddg";
            order = builtins.attrNames search.engines;
            engines = {
              bing = {
                name = "Bing";
                urls = [ { template = "https://www.bing.com/search?q={searchTerms}"; } ];
                definedAliases = [ "@b" ];
              };
              google = {
                name = "Google";
                urls = [ { template = "https://www.google.com/search?q={searchTerms}"; } ];
                definedAliases = [ "@g" ];
              };
              ddg = {
                name = "DuckDuckGo";
                urls = [ { template = "https://duckduckgo.com/?q={searchTerms}"; } ];
                definedAliases = [ "@d" ];
              };
            };
          };
          extensions = [ ];
          settings = {
            "extensions.autoDisableScopes" = 0;
            "mail.ui.display.dateformat.thisweek" = 0;
            "mail.openMessageBehavior" = 2;
            "general.useragent.locale" = "zh-CN";
          };
          extraConfig = "";
          userChrome = "";
          userContent = "";
        };
      };
    };
  };
}
