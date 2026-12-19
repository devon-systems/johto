{
  inputs,
  self,
  ...
}: {
  flake.nixosModules.olivine = {
    networking.hostName = "olivine";
    system.stateVersion = "26.05";

    # Keep downloads, GC, and comin evaluation tight on the 3.9 GiB / 40 GiB VPS.
    nix = {
      settings = {
        download-buffer-size = 64 * 1024 * 1024;
        keep-outputs = false;
      };
      gc.options = "--delete-older-than 3d";
    };

    systemd.services.comin.environment.NIX_CONFIG = "eval-cores = 1";
  };

  flake.nixosConfigurations.olivine = inputs.nixpkgs.lib.nixosSystem {
    system = "x86_64-linux";
    modules = with self.nixosModules; [
      inputs.determinate.nixosModules.default
      inputs.disko.nixosModules.disko
      nixpkgs
      sops
      locale
      timezone
      systemd
      oomd
      swap
      zram
      fstrim
      fwupd
      networkmanager
      resolved
      httpIngress
      audit
      tailscale
      wireguardJohto
      authorizedKeys
      fish
      aly
      shellTools
      direnv
      htop
      nh
      nix
      sudo
      sshd
      fail2ban
      comin
      backupCredentials
      backupMetrics
      k3s
      olivine
      journald
      alloy
      auditLogs
      observabilityCanary
      prometheusNode
      wireguardJohtoMetrics
    ];
  };

  blzrd.nodes.olivine = {
    output = self.nixosConfigurations.olivine.config.system.build.toplevel;
    type = "nixos";
    user = "root";
  };
}
