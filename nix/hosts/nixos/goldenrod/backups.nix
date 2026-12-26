_: {
  flake.nixosModules.goldenrod = {
    config,
    lib,
    pkgs,
    ...
  }: let
    coreRetention = [
      "--keep-daily 7"
      "--keep-weekly 4"
      "--keep-monthly 3"
    ];
    rebuildableRetention = ["--keep-daily 7" "--keep-weekly 4"];

    immichBackupCheck = pkgs.writeShellApplication {
      name = "immich-backup-check";
      runtimeInputs = [pkgs.python3];
      text = ''exec python3 ${./_immich-backup-check.py} "$@"'';
    };

    appBackup = {
      name,
      paths,
      pruneOpts,
      exclude ? [],
      extraBackupArgs ? ["--cleanup-cache" "--compression max" "--no-scan"],
      inhibitsSleep ? true,
      start ? "07:15:00",
      jitter ? "5h",
      backupPrepareCommand ? null,
      backupCleanupCommand ? null,
    }:
      {
        inherit exclude extraBackupArgs inhibitsSleep paths pruneOpts;
        checkOpts = ["--with-cache" "--read-data-subset=1/30"];
        initialize = true;
        passwordFile = config.sops.secrets.restic-password.path;
        rcloneConfigFile = config.sops.secrets.rclone-b2.path;
        repository = "rclone:b2:aly-backups/johto/goldenrod/${name}";
        timerConfig = {
          OnCalendar = "*-*-* ${start} America/New_York";
          Persistent = true;
          RandomizedDelaySec = jitter;
        };
      }
      // lib.optionalAttrs (backupPrepareCommand != null) {inherit backupPrepareCommand;}
      // lib.optionalAttrs (backupCleanupCommand != null) {inherit backupCleanupCommand;};
  in {
    services.restic.backups = {
      albyhub = appBackup {
        name = "albyhub";
        paths = ["/mnt/Data/apps/albyhub"];
        pruneOpts = coreRetention;
      };

      audiobookshelf = appBackup {
        name = "audiobookshelf";
        paths = ["/mnt/Data/apps/audiobookshelf"];
        pruneOpts = rebuildableRetention;
      };

      calibre-web = appBackup {
        name = "calibre-web";
        paths = ["/mnt/Data/apps/calibre-web"];
        pruneOpts = coreRetention;
      };

      forgejo = appBackup {
        name = "forgejo";
        paths = ["/mnt/Data/apps/forgejo"];
        pruneOpts = coreRetention;
      };

      garage = appBackup {
        name = "garage";
        # Garage stops during its backup. Keep this job overnight.
        start = "00:00:00";
        jitter = "3h";
        paths = ["/mnt/Data/apps/garage"];
        pruneOpts = coreRetention;
        backupPrepareCommand = "${pkgs.systemd}/bin/systemctl stop garage";
        backupCleanupCommand = "${pkgs.systemd}/bin/systemctl start garage";
      };

      immich =
        (appBackup {
          name = "immich";
          paths = ["/mnt/Data/apps/immich"];
          pruneOpts = coreRetention;
          extraBackupArgs = ["--cleanup-cache" "--compression max" "--no-scan" "--exclude=/mnt/Data/apps/immich/postgres-johto"];
          backupPrepareCommand = lib.getExe immichBackupCheck;
        })
        // {
          timerConfig = {
            OnCalendar = "*-*-* 03:00:00 America/New_York";
            Persistent = true;
            RandomizedDelaySec = 0;
          };
        };

      jellyfin = appBackup {
        name = "jellyfin";
        paths = ["/mnt/Data/apps/jellyfin"];
        pruneOpts = rebuildableRetention;
      };

      k3s-local-path = appBackup {
        name = "k3s-local-path";
        paths = ["/var/lib/rancher/k3s/storage"];
        pruneOpts = coreRetention;
        extraBackupArgs = [
          "--cleanup-cache"
          # CloudNativePG volumes are backed up by Barman.
          "--exclude=/var/lib/rancher/k3s/storage/*_cnpg-system_*"
        ];
        inhibitsSleep = false;
      };

      linkwarden = appBackup {
        name = "linkwarden";
        paths = ["/mnt/Data/apps/linkwarden"];
        pruneOpts = coreRetention;
      };

      nextcloud = appBackup {
        name = "nextcloud";
        paths = ["/mnt/Data/apps/nextcloud/html"];
        pruneOpts = coreRetention;
      };

      paperless = appBackup {
        name = "paperless";
        paths = ["/mnt/Data/apps/paperless"];
        pruneOpts = coreRetention;
      };

      pinepods = appBackup {
        name = "pinepods";
        paths = ["/mnt/Data/apps/pinepods"];
        pruneOpts = coreRetention;
      };

      plex = appBackup {
        name = "plex";
        paths = ["/mnt/Data/apps/plex"];
        pruneOpts = rebuildableRetention;
        # Exclude live SQLite files while keeping Plex's scheduled .db-YYYY-MM-DD dumps.
        exclude = [
          "/mnt/Data/apps/plex/Library/Application Support/Plex Media Server/Plug-in Support/Databases/*.db"
          "/mnt/Data/apps/plex/Library/Application Support/Plex Media Server/Plug-in Support/Databases/*.db-shm"
          "/mnt/Data/apps/plex/Library/Application Support/Plex Media Server/Plug-in Support/Databases/*.db-wal"
        ];
      };

      qbittorrent = appBackup {
        name = "qbittorrent";
        paths = ["/mnt/Data/apps/qbittorrent"];
        pruneOpts = rebuildableRetention;
      };

      seerr = appBackup {
        name = "seerr";
        paths = ["/mnt/Data/apps/seerr"];
        pruneOpts = rebuildableRetention;
      };

      tautulli = appBackup {
        name = "tautulli";
        paths = ["/mnt/Data/apps/tautulli"];
        pruneOpts = rebuildableRetention;
      };

      terrarium = appBackup {
        name = "terrarium";
        paths = ["/mnt/Data/apps/terrarium"];
        pruneOpts = rebuildableRetention;
      };
    };

    systemd.services = lib.mapAttrs' (name: _:
      lib.nameValuePair "restic-backups-${name}" {
        unitConfig.RequiresMountsFor = ["/mnt/Data"];
        serviceConfig = {
          ExecStartPre = lib.mkBefore ["${pkgs.util-linux}/bin/mountpoint -q /mnt/Data"];
          CPUWeight = 25;
          IOWeight = 25;
        };
      }) (lib.filterAttrs (_: backup:
      backup.paths != null && lib.any (path: path == "/mnt/Data" || lib.hasPrefix "/mnt/Data/" path) backup.paths)
    config.services.restic.backups);
  };
}
