{
  nixosBuilderArgs.userRegistry.lingyu-minimal = {
    identity = { };

    module = ./hm;
  };
}
