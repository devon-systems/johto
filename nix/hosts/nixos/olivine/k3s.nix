_: {
  flake.nixosModules.olivine = {
    services.k3s = {
      role = "server";
      clusterInit = true;
      nodeLabel = ["johto.narwhal-snapper-ts.net/workload=ingress"];

      extraFlags = [
        "--node-ip=10.254.2.2"
        "--advertise-address=10.254.2.2"
        "--kube-controller-manager-arg=terminated-pod-gc-threshold=10"
      ];
    };
  };
}
