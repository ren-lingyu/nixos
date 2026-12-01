{ }: final_: prev_: {
  agent = final_.callPackage ({ callFeature }: callFeature "agent" { hm.module = { }; }) { };
}
