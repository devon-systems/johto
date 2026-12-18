{
  features,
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
    modules =
      features.nixos
      ++ features.admin
      ++ [
        self.nixosModules.k3s
        self.nixosModules.olivine
      ]
      ++ features.monitoring;
  };

  blzrd.nodes.olivine = {
    output = self.nixosConfigurations.olivine.config.system.build.toplevel;
    type = "nixos";
    user = "root";
  };
}
