{
  inputs,
  self,
  sharedPackageSets,
  ...
}: {
  perSystem = {
    lib,
    pkgs,
    system,
    ...
  }: {
    checks = inputs.dvnpkgs.lib.hygiene.mkModuleChecks {
      repoPrefix = "johto";
      inherit self inputs lib pkgs system sharedPackageSets;
      flakeNixPath = ../flake.nix;
      secretsDir = ../secrets;
      keysDir = ../keys;
      stubHostName = "goldenrod";
      metricsDir = "/var/lib/johto-metrics";
      metricsScraper = "prometheus-node";
      clusterDnsSuffix = ".johto:";
      clusterWgInterface = "johto";
      manualSecrets = [
        # Loaded by .envrc for OpenTofu Cloudflare DNS.
        "cloudflare.yaml"
        # Cluster Flux SOPS age identity for `just flux-bootstrap`.
        "flux-age.yaml"
        # Referenced by nix/modules/wifi.nix for future hosts without Ethernet.
        "wifi.yaml"
      ];
      extraNixosStubModules = name:
        lib.optional (name == "b2media") {
          johto.b2media.cacheDir = lib.mkDefault "/tmp/b2media-cache";
        }
        ++ lib.optional (name == "btrfsScrub") {
          # Override baseNixosModules' ext4 stub so btrfsScrub's btrfs assertion passes in isolation.
          fileSystems."/".fsType = lib.mkForce "btrfs";
        };
    };
  };
}
