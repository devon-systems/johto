# Terrarium charts

`dashboard/` and `terrarium/` are copied from [`alyraffauf/terrarium`](https://github.com/alyraffauf/terrarium). The upstream MIT license is in `LICENSE.terrarium`.

Johto's Kubernetes validator renders local charts from the `flux-system` GitRepository. Keep these copies aligned with the image tags in `k8s/*/release.yaml` when upgrading. Workload settings belong in the HelmRelease values.

`terrarium/` comes from commit `66f24284017f6cc07eb428bfbdfd92732d7d80bc`. Its image is pinned in `k8s/terrarium-daemon/release.yaml`.
