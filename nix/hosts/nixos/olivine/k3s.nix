_: {
  flake.nixosModules.olivine = {
    services.k3s = {
      role = "server";
      clusterInit = true;
      nodeLabel = ["johto.narwhal-snapper-ts.net/workload=ingress"];

      extraKubeletConfig = {
        systemReserved = {
          cpu = "250m";
          memory = "1536Mi";
        };
        kubeReserved = {
          cpu = "250m";
          memory = "768Mi";
        };
        # Retain the k3s disk thresholds when adding a memory floor.
        evictionHard = {
          "memory.available" = "512Mi";
          "nodefs.available" = "5%";
          "imagefs.available" = "5%";
        };
        imageGCHighThresholdPercent = 65;
        imageGCLowThresholdPercent = 50;
      };

      extraFlags = [
        "--node-ip=10.254.2.2"
        "--advertise-address=10.254.2.2"
        "--kube-controller-manager-arg=terminated-pod-gc-threshold=10"
      ];
    };
  };
}
