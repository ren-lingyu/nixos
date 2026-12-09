{
  hosts,
  users,
  features,
  workloads,
  data,
}:
hosts.aliyun {
  features.shell = features.shell { };
  workloads.caddy = workloads.caddy {
    ip = data.networks.wireguard.aliyun.nodes.thinkbook;
    port = 18000;
    networkInterface = data.networks.wireguard.aliyun.name;
  };
  users.primary = users.minimal {
    username = "lingyu";
    features.shell = features.shell { };
  };
}
