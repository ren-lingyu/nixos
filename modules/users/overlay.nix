{ extraArgs, descendantOverlay }: final_: prev_: {
  users = extraArgs.lib.makeScope final_.newScope (
    extraArgs.lib.extends descendantOverlay (_: {
      inherit (extraArgs.llib.modules) callUser;
      inputs = { };
    })
  );
}
