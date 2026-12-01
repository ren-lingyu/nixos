{ }: final_: prev_: {
  beta = final_.callPackage ({ callHost, alpha }: callHost "beta" {
    facts = {
      number = alpha.facts.number + 1;
      users.backup = 1000;
      wireguard = { endpoint = null; publicKey = "fixture-beta"; listenPort = null; };
    };
    module = throw "unexpected beta module";
  }) { };
}
