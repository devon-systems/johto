_: {
  flake.nixosModules.networkmanager = {
    key = "johto.nixosModules.networkmanager";
    networking.networkmanager.enable = true;
  };
}
