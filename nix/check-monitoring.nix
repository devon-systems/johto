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
    hosts = lib.mapAttrs (_: host: host.config) self.nixosConfigurations;
    prometheusHosts = lib.filterAttrs (_: config: config.services.prometheus.enable) hosts;
    ruleFiles = lib.concatLists (lib.mapAttrsToList (host: config:
      config.services.prometheus.ruleFiles
      ++ lib.imap0 (index: rules: pkgs.writeText "prometheus-${host}-${toString index}.yaml" rules) config.services.prometheus.rules)
    prometheusHosts);
    alloyHosts = lib.filterAttrs (_: config: config.services.alloy.enable) hosts;
    alloyConfigs = lib.mapAttrsToList (host: config:
      pkgs.linkFarm "alloy-${host}" (lib.mapAttrsToList (name: file: {
        name = lib.removePrefix "alloy/" name;
        path = file.source;
      }) (lib.filterAttrs (name: file: file.enable && lib.hasPrefix "alloy/" name && lib.hasSuffix ".alloy" name) config.environment.etc)))
    alloyHosts;
  in {
    checks =
      {
        immich-backup-check = let
          source = lib.fileset.toSource {
            root = ../.;
            fileset = lib.fileset.unions [
              ./hosts/nixos/goldenrod/_immich-backup-check.py
              ../scripts/tests/test_immich_backup_check.py
            ];
          };
        in
          pkgs.runCommand "immich-backup-check-tests" {
            nativeBuildInputs = [pkgs.python3];
          } ''
            python3 -m unittest discover -s ${source}/scripts/tests -p 'test_immich_backup_check.py' -v
            touch "$out"
          '';
      }
      // lib.optionalAttrs (lib.hasSuffix "-linux" system) {
        prometheus-rules =
          pkgs.runCommand "prometheus-rules" {
            nativeBuildInputs = [pkgs.prometheus.cli];
          } ''
            promtool check rules ${lib.escapeShellArgs (map toString ruleFiles)}
            touch "$out"
          '';

        monitoring-queries = inputs.dvnpkgs.lib.hygiene.mkMonitoringQueryCheck {
          inherit lib pkgs;
          prometheusConfig = self.nixosConfigurations.olivine.config.services.prometheus;
        };

        alloy-config =
          pkgs.runCommand "alloy-config" {
            nativeBuildInputs = [pkgs.grafana-alloy];
          } ''
            ${lib.concatMapStringsSep "\n" (config: "alloy validate ${lib.escapeShellArg (toString config)}") alloyConfigs}
            alloy validate ${self.lib.repoFile "k8s/alloy/config.alloy"}
            touch "$out"
          '';
      };
  };
}
