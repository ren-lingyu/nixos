{ }: final_: prev_: {
  demo = final_.callPackage ({ callWorkload }: callWorkload "demo" { module = { }; }) { };
}
