{
  hosts,
  users,
  features,
  workloads,
  hostTopology,
}:
hosts.aliyun {
  features.shell = features.shell { };
  workloads.caddy = workloads.caddy {
    ip = hostTopology.aliyun.nodes.thinkbook;
    port = 18000;
    networkInterface = hostTopology.aliyun.name;
  };
  users."1000" = users.minimal {
    username = "lingyu";
    features.shell = features.shell { };
  };
}
