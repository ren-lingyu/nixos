{
  imports = [ ./secrets ];

  nixosBuilderArgs.userRegistry.lingyu = {
    identity = { };

    module = ./hm;

    features.agent.module = { config, ... }: {
      pi.providers = {
        deepseek = {
          enable = true;
          apiKeyFile = config.secrets.deepseek.apiKey.pi.path;
        };
        moonshot-cn = {
          enable = true;
          apiKeyFile = config.secrets.moonshot.cn.apiKey.pi.path;
        };
        zai-cn = {
          enable = true;
          apiKeyFile = config.secrets.zai.cn.apiKey.pi.path;
        };
      };
    };
  };
}
