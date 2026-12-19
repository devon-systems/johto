{
  inputs,
  self,
  ...
}: {
  flake.nixosModules.olivine = {
    networking.hostName = "olivine";
    system.stateVersion = "26.05";
  };

  flake.nixosConfigurations.olivine = inputs.nixpkgs.lib.nixosSystem {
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
