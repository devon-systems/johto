# Terrarium charts

`dashboard/`, `read-observer/`, and `terrarium/` are copied from [`alyraffauf/terrarium`](https://github.com/alyraffauf/terrarium). The upstream MIT license is in `LICENSE.terrarium`.

Johto's Kubernetes validator renders local charts from the `flux-system` GitRepository. Keep these copies aligned with the image tags in `k8s/*/release.yaml` when upgrading. Workload settings belong in the HelmRelease values.

`terrarium/` comes from commit `d6b3d44a466707cde72f088d7a61c4b95a1d7aaa`. Its image is pinned in `k8s/terrarium-daemon/release.yaml`.
