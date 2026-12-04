{
  resources,
  runCommand,
  llibModules,
}:
let
  registryFor = hosts: (resources.overrideScope (_: _: { inherit hosts; })).data.hosts;
  factsFor =
    secondNumber:
    registryFor {
      first.facts.number = 3;
      second.facts.number = secondNumber;
    };
  callHost = llibModules.callHost {
    base = throw "Host facts forced Base";
    mkHostNetworkModule = throw "Host facts forced network module";
  };
  first = callHost "first" {
    number = 3;
    nixosModule = throw "Host facts forced nixosModule";
  };
  second = callHost "second" {
    number = 7;
    nixosModule = throw "Host facts forced nixosModule";
  };
  invalid = second.override {
    identity.keys.ssh = {
      type = "ed25519";
      public.key = 42;
    };
  };
in
assert
  factsFor 7 == {
    first.number = 3;
    second.number = 7;
  };
assert !(builtins.tryEval (factsFor 3)).success;
assert
  registryFor { inherit first second; } == {
    first = first.facts;
    second = second.facts;
  };
assert (builtins.tryEval invalid.facts).success;
assert
  !(builtins.tryEval (registryFor {
    inherit first;
    second = invalid;
  })).success;
assert
  !(builtins.tryEval (registryFor {
    first.facts.number = 3;
    first.facts.nested = throw "Invalid nested fact";
  })).success;
runCommand "nixos-host-facts" { } "touch $out"
