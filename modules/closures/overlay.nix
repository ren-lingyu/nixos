{ extraArgs, descendantOverlay }: final_: prev_: {
  closures = extraArgs.lib.makeScope final_.newScope (
    extraArgs.lib.extends descendantOverlay (self_: {
      inherit (final_)
        hosts
        users
        features
        workloads
        hostTopology
        ;
      inputs = { inherit (final_.inputs) nixosSystem; };
      callClosure = extraArgs.llib.modules.callClosure self_.callPackage self_.inputs.nixosSystem;
    })
  );
}
