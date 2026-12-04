{ }: final_: prev_: {
  lingyu = final_.callUser "lingyu" {
    identity = { };

    homeModule = ./hm;

    secrets = {
      email = {
        nku.rekeyFile = ./secrets/email/nku.age;
        tb.rekeyFile = ./secrets/email/tb.age;
        ucas.rekeyFile = ./secrets/email/ucas.age;
      };
      nutstore = {
        user.rekeyFile = ./secrets/nutstore/user.age;
        pass.rekeyFile = ./secrets/nutstore/pass.age;
      };
      "123cloud" = {
        user.rekeyFile = ./secrets/123cloud/user.age;
        pass.rekeyFile = ./secrets/123cloud/pass.age;
      };
      cloudflare = {
        access_key_id.rekeyFile = ./secrets/cloudflare/access_key_id.age;
        secret_access_key.rekeyFile = ./secrets/cloudflare/secret_access_key.age;
        endpoint.rekeyFile = ./secrets/cloudflare/endpoint.age;
      };
      alibabacloud.oss = {
        access_key_id.rekeyFile = ./secrets/alibabacloud/oss/access_key_id.age;
        secret_access_key.rekeyFile = ./secrets/alibabacloud/oss/secret_access_key.age;
      };
      deepseek.apiKey.pi.rekeyFile = ./secrets/deepseek/apiKey/pi.age;
      moonshot.cn.apiKey.pi.rekeyFile = ./secrets/moonshot/cn/apiKey/pi.age;
      zai.cn.apiKey.pi.rekeyFile = ./secrets/zai/cn/apiKey/pi.age;
    };

    featureModules.agent = { config, ... }: {
      pi.providers = {
        deepseek = {
          enable = true;
          apiKeyFile = config.self.secrets.deepseek.apiKey.pi.path;
        };
        moonshot-cn = {
          enable = true;
          apiKeyFile = config.self.secrets.moonshot.cn.apiKey.pi.path;
        };
        zai-cn = {
          enable = true;
          apiKeyFile = config.self.secrets.zai.cn.apiKey.pi.path;
        };
      };
    };
  };
}
