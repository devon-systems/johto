{
  inputs,
  self,
  ...
}: {
  flake.nixosModules.wireguardJohtoMetrics = {
    config,
    lib,
    pkgs,
    ...
  }: let
    peerNodes = removeAttrs (import ./_nodes.nix) [config.networking.hostName];
    peerName = builtins.head (builtins.attrNames peerNodes);
    peer = peerNodes.${peerName};
    wireguardMetrics = inputs.dvnpkgs.packages.${pkgs.stdenv.hostPlatform.system}.wireguard-metrics;
  in {
    imports = [
      self.nixosModules.prometheusNode
      self.nixosModules.wireguardJohto
    ];

    systemd.services.johto-wireguard-metrics = {
      description = "Publish WireGuard peer metrics";
      after = ["wireguard-johto.service" "systemd-tmpfiles-setup.service"];
      requires = ["wireguard-johto.service"];
      serviceConfig = {
        Type = "oneshot";
        ExecStart = lib.escapeShellArgs [
          (lib.getExe wireguardMetrics)
          "--interface"
          "johto"
          "--output"
          "/var/lib/johto-metrics/wireguard-johto.prom"
          "--prefix"
          "johto_wireguard_peer_"
          "--peer"
          "${peer.publicKey}=${peerName}"
        ];
      };
    };

    systemd.timers.johto-wireguard-metrics = {
      description = "Publish WireGuard peer metrics every 30 seconds";
      wantedBy = ["timers.target"];
      timerConfig = {
        OnBootSec = "30s";
        OnUnitActiveSec = "30s";
      };
    };
  };
}
