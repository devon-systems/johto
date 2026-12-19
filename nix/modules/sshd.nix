_: {
  flake.nixosModules.sshd = {
    key = "johto.nixosModules.sshd";

    services.openssh = {
      enable = true;
      openFirewall = true;

      settings = {
        KbdInteractiveAuthentication = false;
        PasswordAuthentication = false;
      };
    };
  };
}
