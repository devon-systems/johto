{
  inputs,
  self,
  ...
}: {
  # Import order affects merged lists such as systemPackages and k3s.extraFlags.
  _module.args.features = {
    nixos = with self.nixosModules; [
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
    ];

    admin = with self.nixosModules; [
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
    ];

    monitoring = with self.nixosModules; [
      journald
      alloy
      auditLogs
      observabilityCanary
      prometheusNode
      wireguardJohtoMetrics
    ];
  };
}
