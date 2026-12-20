{self, ...}: {
  flake.nixosModules.olivine = {config, ...}: {
    sops.secrets.nix-remote-builder-private = {
      sopsFile = self.lib.repoFile "secrets/nix-remote-builder.yaml";
      key = "private";
      mode = "0400";
    };

    nix = {
      distributedBuilds = true;
      buildMachines = [
        {
          hostName = "10.254.2.3";
          protocol = "ssh";
          sshUser = "nix-remote-builder";
          sshKey = config.sops.secrets.nix-remote-builder-private.path;
          system = "x86_64-linux";
          maxJobs = 1;
          speedFactor = 1;
          supportedFeatures = ["benchmark" "big-parallel" "kvm" "nixos-test"];
        }
      ];

      settings.builders-use-substitutes = true;
    };
  };
}
