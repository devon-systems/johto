_: {
  flake.nixosModules.tuned = {
    services.tuned.enable = true;
  };
}
