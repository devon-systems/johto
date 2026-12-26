_: {
  flake.nixosModules.goldenrod = {pkgs, ...}: {
    fileSystems = {
      "/mnt/Data" = {
        device = "/dev/disk/by-id/ata-CT4000BX500SSD1_2447E9959972";
        fsType = "btrfs";
        options = ["compress=zstd" "noatime" "nofail"];
      };

      "/mnt/Media" = {
        device = "/dev/disk/by-id/ata-ST14000NM001G-2KJ103_ZL201XNJ-part1";
        fsType = "btrfs";
        options = ["subvol=@media" "compress=zstd" "noatime" "nofail"];
      };
    };

    systemd.tmpfiles.rules = [
      "d /mnt/Data/apps 0755 root root - -"
      "d /mnt/Data/apps/albyhub 0755 root root - -"
      "d /mnt/Data/apps/audiobookshelf 0755 root root - -"
      "d /mnt/Data/apps/audiobookshelf/config 0755 root root - -"
      "d /mnt/Data/apps/audiobookshelf/metadata 0755 root root - -"
      "d /mnt/Data/apps/linkwarden 0750 1000 1000 - -"
      "d /mnt/Data/apps/forgejo 0755 root root - -"
      "d /mnt/Data/apps/qbittorrent 0750 888 888 - -"
      "d /mnt/Data/apps/seerr 0755 1000 1000 - -"
      "d /mnt/Data/apps/tautulli 0700 1000 100 - -"
      "z /mnt/Data/apps/tautulli/config.ini 0600 1000 100 - -"
      "z /mnt/Data/apps/tautulli/tautulli.db 0600 1000 100 - -"
      "d /mnt/Data/apps/terrarium 0750 10001 10001 - -"
      "d /mnt/Data/apps/jellyfin 0755 root root - -"
      # Disable btrfs CoW on database and VM image directories to avoid WAL/random-write fragmentation.
      "h /mnt/Data/apps/albyhub/albyhub - - - - +C"
      "h /mnt/Data/apps/audiobookshelf/config - - - - +C"
      "h /mnt/Data/apps/calibre-web/config - - - - +C"
      "h /mnt/Data/apps/forgejo/gitea - - - - +C"
      "h /mnt/Data/apps/jellyfin/data - - - - +C"
      "h /mnt/Data/apps/paperless/data - - - - +C"
      "h /mnt/Data/apps/plex/Library/Application\\x20Support/Plex\\x20Media\\x20Server/Plug-in\\x20Support/Databases - - - - +C"
      "h /mnt/Data/apps/seerr/db - - - - +C"
      "h /mnt/Data/apps/tautulli - - - - +C"
      "h /mnt/Data/apps/terrarium - - - - +C"
      "h /mnt/Data/microvms - - - - +C"
      "h /mnt/Data/vms - - - - +C"
      "d /mnt/Data/cache 0755 root root - -"
      "d /mnt/Data/cache/jellyfin 0755 root root - -"
      "d /mnt/Data/cache/plex 0755 1000 1000 - -"
      "d /mnt/Data/cache/plex-plugin-support 0755 1000 1000 - -"
      "d /mnt/Data/cache/tautulli 0700 1000 100 - -"
      "d /mnt/Data/user 0755 root root - -"
      "d /mnt/Data/legacy 0755 root root - -"
      "z /mnt/Media/Downloads 2775 - 100 - -"
      "z /mnt/Media/Anime 2775 - 100 - -"
      "z /mnt/Media/Shows 2775 - 100 - -"
      "z /mnt/Media/Movies 2775 - 100 - -"
      "z /mnt/Media/Music 2775 - 100 - -"
    ];

    # systemd-tmpfiles refuses to traverse aly-owned /mnt/Data/apps/immich into
    # root/postgres-owned subdirectories, so set nodatacow on Immich's PGDATA here.
    systemd.services.immich-postgres-nodatacow = {
      description = "Disable btrfs CoW on Immich PostgreSQL data directories";
      wantedBy = ["multi-user.target"];
      after = ["local-fs.target"];
      unitConfig = {
        RequiresMountsFor = ["/mnt/Data"];
        ConditionPathExists = "/mnt/Data/apps/immich/postgres-johto/pgdata";
      };
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        ExecStart = "${pkgs.e2fsprogs}/bin/chattr +C /mnt/Data/apps/immich/postgres-johto /mnt/Data/apps/immich/postgres-johto/pgdata /mnt/Data/apps/immich/postgres-johto/pgdata/pg_wal";
      };
    };
  };
}
