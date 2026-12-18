_: {
  flake.nixosModules.authorizedKeys = {
    lib,
    self,
    ...
  }: let
    alyKeyFiles = lib.pipe (builtins.readDir (self + "/keys")) [
      builtins.attrNames
      (lib.filter (file: lib.hasPrefix "aly_" file && lib.hasSuffix ".pub" file))
      (lib.map (file: self.lib.repoFile "keys/${file}"))
    ];
  in {
    users.users.aly.openssh.authorizedKeys.keyFiles = alyKeyFiles;
    users.users.root.openssh.authorizedKeys.keyFiles = alyKeyFiles;
  };
}
