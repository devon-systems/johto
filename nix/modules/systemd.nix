_: {
  flake.nixosModules.systemd = {
    systemd = {
      coredump.enable = false;
      enableEmergencyMode = false;
    };

    # tuned pulls gtk+3 (and transitively mesa-libgbm/wayland) on bare-metal hosts.
    system.forbiddenDependenciesRegexes = [
      "chromium"
      "electron"
      "firefox"
      "gtk4"
      "qtbase"
      "rustc"
      "texlive"
      "webkitgtk"
    ];
  };
}
