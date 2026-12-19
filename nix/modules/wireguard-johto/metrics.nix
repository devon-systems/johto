{self, ...}: {
  flake.nixosModules.wireguardJohtoMetrics = {
    config,
    lib,
    pkgs,
    ...
  }: let
    peerNodes = removeAttrs (import ./_nodes.nix) [config.networking.hostName];
    peerName = builtins.head (builtins.attrNames peerNodes);
    peer = peerNodes.${peerName};
    wireguard = lib.getExe pkgs.wireguard-tools;
    gawk = lib.getExe pkgs.gawk;

    wireguardMetrics = pkgs.writeShellApplication {
      name = "johto-wireguard-metrics";
      runtimeInputs = [pkgs.coreutils pkgs.gawk pkgs.wireguard-tools];
      text = ''
        set -eu

        directory=/var/lib/johto-metrics
        output="$directory/wireguard-johto.prom"
        temporary=$(mktemp "$directory/wireguard-johto.XXXXXX")
        trap 'rm -f "$temporary"' EXIT

        ${wireguard} show johto dump | ${gawk} \
          -v peer_key='${peer.publicKey}' \
          -v peer_name='${peerName}' \
          '
            $1 == peer_key {
              found = 1
              printf "johto_wireguard_peer_latest_handshake_timestamp_seconds{peer=\"%s\"} %s\n", peer_name, $5
              printf "johto_wireguard_peer_receive_bytes_total{peer=\"%s\"} %s\n", peer_name, $6
              printf "johto_wireguard_peer_transmit_bytes_total{peer=\"%s\"} %s\n", peer_name, $7
            }
            END {
              if (!found) exit 1
            }
          ' > "$temporary"

        chmod 0644 "$temporary"
        mv "$temporary" "$output"
      '';
    };
  in {
    imports = [self.nixosModules.wireguardJohto];

    systemd.services.johto-wireguard-metrics = {
      description = "Publish WireGuard peer metrics";
      after = ["wireguard-johto.service" "systemd-tmpfiles-setup.service"];
      requires = ["wireguard-johto.service"];
      serviceConfig.Type = "oneshot";
      script = "${lib.getExe wireguardMetrics}";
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
