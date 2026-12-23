_: {
  flake.nixosModules.olivine = {
    lib,
    pkgs,
    ...
  }: let
    report = pkgs.writeShellApplication {
      name = "johto-resource-report";
      runtimeInputs = [pkgs.python3 pkgs.coreutils];
      text = ''
        python3 ${./_resource-report.py} 127.0.0.1 > weekly.tsv.tmp
        mv weekly.tsv.tmp weekly.tsv
      '';
    };
  in {
    systemd.timers.johto-resource-report = {
      wantedBy = ["timers.target"];
      timerConfig = {
        OnCalendar = "Mon *-*-* 09:00:00";
        Persistent = true;
      };
    };

    systemd.services.johto-resource-report = {
      description = "Summarize Johto resource usage over the last week";
      after = ["prometheus.service"];
      wants = ["prometheus.service"];
      serviceConfig = {
        Type = "oneshot";
        ExecStart = lib.getExe report;
        DynamicUser = true;
        StateDirectory = "johto-resource-report";
        WorkingDirectory = "/var/lib/johto-resource-report";
      };
    };
  };
}
