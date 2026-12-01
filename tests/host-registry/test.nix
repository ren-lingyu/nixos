{ resources, runCommand }:
builtins.deepSeq resources.hostRegistry (runCommand "nixos-host-registry" { } "touch $out")
