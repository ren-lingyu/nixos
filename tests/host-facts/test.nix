{ resources, runCommand }:
let
  factsFor =
    secondNumber:
    (resources.overrideScope (
      _: _: {
        hosts = {
          first.facts.number = 3;
          second.facts.number = secondNumber;
        };
      }
    )).data.hosts;
in
assert
  factsFor 7 == {
    first.number = 3;
    second.number = 7;
  };
assert !(builtins.tryEval (builtins.deepSeq (factsFor 3) true)).success;
runCommand "nixos-host-facts" { } "touch $out"
