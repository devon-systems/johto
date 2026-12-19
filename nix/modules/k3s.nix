{self, ...}: {
  flake.nixosModules.k3s = {config, ...}: {
    imports = [
      self.nixosModules.sops
      self.nixosModules.wireguardJohto
    ];

    sops.secrets.k3s-token = {
      sopsFile = self.lib.repoFile "secrets/k3s.yaml";
      key = "TOKEN";
      mode = "0400";
    };

    services.k3s = {
      enable = true;
      tokenFile = config.sops.secrets.k3s-token.path;
      extraFlags = ["--flannel-iface=johto"];

      # Leave ordinary pods their usual 30-second termination budget.
      gracefulNodeShutdown = {
        enable = true;
        shutdownGracePeriod = "45s";
        shutdownGracePeriodCriticalPods = "10s";
      };
    };

    systemd.services.k3s = {
      after = ["wireguard-johto.target"];
      wants = ["wireguard-johto.target"];
    };
  };
}
