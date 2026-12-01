{ }: final_: prev_: {
  alpha = final_.callPackage ({ callHost, label }: callHost "alpha" {
    facts = {
      number = 1;
      users = { primary = 1000; secondary = 1001; spare = 1002; };
      monitors.default.role = "default";
      inherit label;
      wireguard = { endpoint = { }; publicKey = "fixture-alpha"; listenPort = 51820; };
    };
    module = { host, ... }: { observedHost = host.label; };
  }) { };
}
