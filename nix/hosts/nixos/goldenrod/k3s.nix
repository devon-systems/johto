_: {
  flake.nixosModules.goldenrod = _: {
    services.k3s = {
      role = "agent";
      serverAddr = "https://10.254.2.2:6443";
      nodeLabel = ["johto.narwhal-snapper-ts.net/workload=media"];

      extraKubeletConfig = {
        systemReserved = {
          cpu = "250m";
          memory = "2Gi";
        };
        kubeReserved = {
          cpu = "250m";
          memory = "512Mi";
        };
        # Retain the k3s disk thresholds when adding a memory floor.
        evictionHard = {
          "memory.available" = "1Gi";
          "nodefs.available" = "5%";
          "imagefs.available" = "5%";
        };
      };

      extraFlags = [
        "--data-dir=/var/lib/rancher/k3s-johto"
        "--node-ip=10.254.2.3"
      ];
    };
  };
}
