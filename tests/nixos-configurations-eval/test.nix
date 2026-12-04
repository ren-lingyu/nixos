{ nixosConfigurations, runCommand }:
builtins.deepSeq (builtins.mapAttrs (
  name: configuration:
  builtins.addErrorContext "while evaluating nixosConfigurations.${name}.config.system.build.toplevel.drvPath" configuration.config.system.build.toplevel.drvPath
) nixosConfigurations) (runCommand "nixos-configurations-eval" { } "touch $out")
