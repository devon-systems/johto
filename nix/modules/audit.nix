_: {
  flake.nixosModules.audit = {lib, ...}: {
    key = "johto.nixosModules.audit";
    users.groups.audit = {};
    security.audit = {
      enable = true;
      backlogLimit = 8192;
      rules = [
        # Plex subprocess arguments can contain tokens. Keep executable, UID, and PID history.
        "-a never,exclude -F msgtype=EXECVE"
        "-a never,exclude -F msgtype=PROCTITLE"
        "-a always,exit -F arch=b64 -S execve,execveat -F success=1 -k process_exec"
        "-a always,exit -F arch=b32 -S execve,execveat -F success=1 -k process_exec"
      ];
    };
    security.auditd = {
      enable = true;
      settings = {
        log_group = "audit";
        max_log_file = 64;
        num_logs = 16;
        max_log_file_action = "ROTATE";
        space_left_action = "SYSLOG";
        admin_space_left_action = "SUSPEND";
        disk_full_action = "SUSPEND";
        disk_error_action = "SYSLOG";
      };
    };
    systemd.services.auditd.serviceConfig = {
      Group = "audit";
      # Upstream sets 0700; allow the audit group to read /var/log/audit.
      LogsDirectoryMode = lib.mkForce "0750";
    };
  };
}
