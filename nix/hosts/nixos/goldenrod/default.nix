{
  inputs,
  self,
  ...
}: {
  flake.nixosModules.goldenrod = {
    networking.hostName = "goldenrod";
    system.stateVersion = "26.05";
  };

  flake.nixosConfigurations.goldenrod = inputs.nixpkgs.lib.nixosSystem {
    system = "x86_64-linux";
    specialArgs = {inherit self;};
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
      btrfsScrub
      fstrim
      fwupd
      networkmanager
      firewall
      audit
      tailscale
      wireguardJohto
      b2media
      autoUpgrade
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
      tuned
      smartd
      smartctl
      filesystemMetrics
      goldenrod
      k3s
      lanzaboote
      journald
      alloy
      auditLogs
      observabilityCanary
      prometheusNode
      wireguardJohtoMetrics
    ];
  };

  blzrd.nodes.goldenrod = {
    output = self.nixosConfigurations.goldenrod.config.system.build.toplevel;
    type = "nixos";
    user = "root";
  };
}
