_: {
  flake.nixosModules.smartctl = {
    services.prometheus.exporters.smartctl = {
      enable = true;
      maxInterval = "5m";
      extraFlags = ["--smartctl.powermode-check=standby"];
    };
  };
}
