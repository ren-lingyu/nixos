{
  lib,
  runCommand,
  types,
}:
let
  assertEqual =
    name_: expected_: actual_:
    if actual_ == expected_ then true else throw "Test `${name_}` failed: values differ.";

  assertTrue = name_: value_: if value_ then true else throw "Test `${name_}` failed: expected true.";

  evaluationFails = value_: !(builtins.tryEval (builtins.deepSeq value_ true)).success;

  evalValue =
    type_: value_:
    (lib.evalModules {
      modules = [
        {
          options = {
            value = lib.mkOption { type = type_; };
          };
          config = {
            value = value_;
          };
        }
      ];
    }).config.value;

  evalMonitors = evalValue types.monitors;
  evalAge = evalValue types.identities.age;
  evalSsh = evalValue types.identities.ssh;

  monitor_ =
    (evalMonitors {
      "eDP-1" = {
        mode = {
          width = 3072;
          height = 1920;
          refresh = 120.0;
        };
        scale = 1.5;
      };
    })."eDP-1";

  tests_ = [
    (assertEqual "age public key default" null (evalAge { }).public.key)
    (assertEqual "age private path default" null (evalAge { }).private.path)
    (assertEqual "age private key accepts a path" ./test.nix
      (evalAge { private.key = ./test.nix; }).private.key
    )
    (assertTrue "age rejects empty private path" (
      evaluationFails (evalAge { private.path = ""; }).private.path
    ))
    (assertTrue "SSH requires a key type" (evaluationFails (evalSsh { }).type))
    (assertTrue "SSH rejects null key type" (evaluationFails (evalSsh { type = null; }).type))
    (assertTrue "SSH rejects empty key type" (evaluationFails (evalSsh { type = ""; }).type))
    (assertTrue "SSH rejects numeric key type" (evaluationFails (evalSsh { type = 1; }).type))
    (assertEqual "SSH accepts an arbitrary nonempty key type" "fixture-type"
      (evalSsh { type = "fixture-type"; }).type
    )
    (assertEqual "SSH age recipient default" null (evalSsh { type = "ed25519"; }).public.ageRecipient)
    (assertEqual "SSH private key default" null (evalSsh { type = "ed25519"; }).private.key)
    (assertEqual "SSH private key accepts a string" "fixture"
      (evalSsh {
        type = "ed25519";
        private.key = "fixture";
      }).private.key
    )
    (assertTrue "SSH rejects a numeric public key" (
      evaluationFails
        (evalSsh {
          type = "ed25519";
          public.key = 1;
        }).public.key
    ))

    (assertEqual "monitor name default" "eDP-1" monitor_.name)
    (assertEqual "monitor role default" null monitor_.role)
    (assertEqual "monitor width" 3072 monitor_.mode.width)
    (assertEqual "monitor refresh" 120.0 monitor_.mode.refresh)
    (assertEqual "monitor scale" 1.5 monitor_.scale)
    (assertTrue "monitor rejects empty name" (
      evaluationFails ((evalMonitors { broken.name = ""; }).broken.name)
    ))
    (assertTrue "monitor rejects zero width" (
      evaluationFails (
        (evalMonitors {
          broken.mode = {
            width = 0;
            height = 1080;
          };
        }).broken.mode.width
      )
    ))
  ];
in
assert builtins.deepSeq tests_ true;
runCommand "nixos-lib-types" { } ''
  touch $out
''
