{ }: final_: prev_: {
  desktop = final_.callPackage ({ callFeature }: callFeature "desktop" {
    os = {
      module = { host, ... }: { features.desktop.monitor = host.monitors.default.role; };
      configure = { osValue }: { features.desktop.value = osValue; };
    };
    hm = {
      module = { osConfig, ... }: { features.desktop.monitor = osConfig.features.desktop.monitor; };
      configure = { hmValue }: { features.desktop.value = hmValue; };
    };
  }) { };
}
