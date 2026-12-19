{self, ...}: {
  flake.nixosModules.wireguardJohto = {
    config,
    lib,
    pkgs,
    ...
  }: let
    nodes = import ./_nodes.nix;
    hostName = config.networking.hostName;
    currentNode = nodes.${hostName};
    peerNodes = removeAttrs nodes [hostName];
    resolvectl = lib.getExe' pkgs.systemd "resolvectl";

    makePeer = _: node:
      {
        allowedIPs = ["${node.address}/32"];
        persistentKeepalive = 25;
        inherit (node) publicKey;
      }
      // lib.optionalAttrs (node ? endpoint) {inherit (node) endpoint;};
  in {
    key = "johto.nixosModules.wireguardJohto";
    imports = [
      self.nixosModules.resolved
      self.nixosModules.sops
    ];

    sops.secrets.wireguard-johto-private = {
      sopsFile = self.lib.repoFile "secrets/wireguard-johto.yaml";
      key = hostName;
      mode = "0400";
      restartUnits = ["wireguard-johto.service"];
    };

    networking = {
      firewall = {
        allowedUDPPorts = [51820];
        trustedInterfaces = lib.mkBefore ["johto"];
      };

      wireguard.interfaces.johto = {
        ips = ["${currentNode.address}/24"];
        listenPort = 51820;
        privateKeyFile = config.sops.secrets.wireguard-johto-private.path;
        postSetup = ''
          ${resolvectl} dns johto 10.254.2.2
          ${resolvectl} domain johto ~johto
          ${resolvectl} default-route johto false
        '';
        peers = lib.mapAttrsToList makePeer peerNodes;
      };
    };

    systemd.services.wireguard-johto.after = ["systemd-resolved.service"];
  };
}
