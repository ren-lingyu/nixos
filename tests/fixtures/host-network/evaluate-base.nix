{
  base,
  callHost,
  hosts,
  nixosSystem,
}:
let
  baseFixture_ = {
    nixpkgs.hostPlatform = "x86_64-linux";
    system.stateVersion = "26.11";
    self = {
      bluetooth.enable = false;
      bootManager.enable = false;
      networkmanager.enable = false;
      power.enable = false;
    };
  };
in
{
  registry,
  hostName,
  modules,
  wireguardPrivateKey ? ./evaluate-base.nix,
}:
let
  networks = hosts.mkWireGuardNetworkData { inherit registry; };
  entry = registry.${hostName};
  fixtureHost =
    callHost
      {
        inherit base;
        mkHostNetworkModule = hosts.mkHostNetworkModule {
          inherit registry networks;
          topology = hosts.mkWireGuardTopology networks;
        };
      }
      hostName
      {
        inherit (entry) number;
        publicIpAddress = entry.publicIpAddress or null;
        wireguard =
          if entry.wireguard == null then null else entry.wireguard // { privateKey = wireguardPrivateKey; };
        identity.keys.ssh = {
          public.key = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAINdamAGCsQq31Uv+08lkBzoO4XLz2qYjJa8CGmj3B1Ea";
          private.path = "/etc/ssh/ssh_host_ed25519_key";
        };
        nixosModule = baseFixture_;
      };
  host = fixtureHost { };
in
(nixosSystem {
  system = null;
  modules = [ host.nixosModule ] ++ modules;
}).config
