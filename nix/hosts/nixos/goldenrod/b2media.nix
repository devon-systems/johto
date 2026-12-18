_: {
  flake.nixosModules.goldenrod = {
    myNixOs.profile.b2media = {
      cacheDir = "/mnt/Data/cache/rclone";
      audioCacheSize = "50G";
      audioReadAhead = "3G";
      videoCacheSize = "300G";
      videoReadAhead = "5G";
    };
  };
}
