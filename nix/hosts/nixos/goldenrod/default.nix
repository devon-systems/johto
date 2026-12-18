{
  features,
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
    modules =
      features.nixos
      ++ [
        self.nixosModules.b2media
        self.nixosModules.autoUpgrade
      ]
      ++ features.admin
      ++ [
        self.nixosModules.tuned
        self.nixosModules.smartd
        self.nixosModules.smartctl
        self.nixosModules.filesystemMetrics
        self.nixosModules.goldenrod
        self.nixosModules.k3s
        self.nixosModules.lanzaboote
      ]
      ++ features.monitoring;
  };

  blzrd.nodes.goldenrod = {
    output = self.nixosConfigurations.goldenrod.config.system.build.toplevel;
    type = "nixos";
    user = "root";
  };
}
