{
  inputs,
  self,
  ...
}: {
  perSystem = {
    lib,
    pkgs,
    system,
    ...
  }: let
    immichSource = lib.fileset.toSource {
      root = ../.;
      fileset = lib.fileset.unions [
        ./hosts/nixos/goldenrod/_immich-backup-check.py
        ../scripts/tests/test_immich_backup_check.py
      ];
    };
  in {
    checks =
      {
        immich-backup-check =
          pkgs.runCommand "immich-backup-check-tests" {
            nativeBuildInputs = [pkgs.python3];
          } ''
            python3 -m unittest discover -s ${immichSource}/scripts/tests -p 'test_immich_backup_check.py' -v
            touch "$out"
          '';
      }
      // inputs.dvnpkgs.lib.hygiene.mkMonitoringChecks {
        inherit lib pkgs system self;
        alloyK8sConfig = self.lib.repoFile "k8s/alloy/config.alloy";
        prometheusQueryConfig = self.nixosConfigurations.olivine.config.services.prometheus;
      };
  };
}
