{ extraArgs, descendantOverlay }: final_: prev_: {
  workloads = extraArgs.lib.makeScope final_.newScope (
    extraArgs.lib.extends descendantOverlay (_: {
      inherit (extraArgs.llib.modules) callWorkload;
      inputs = { };
    })
  );
}
