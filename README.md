# johto

NixOS, k3s, and OpenTofu configuration for my personal homelab. Johto manages
hosts, applications, private networking, Cloudflare DNS, and backups.

See also [Hoenn](https://github.com/devon-systems/hoenn) for personal machines,
[Sinnoh](https://github.com/devon-systems/sinnoh) for production services, and
[Kanto](https://github.com/devon-systems/kanto) for shared inference.

## Architecture

| Host                                               | Role                                                                                 |
| -------------------------------------------------- | ------------------------------------------------------------------------------------ |
| [`olivine`](nix/hosts/nixos/olivine/README.md)     | k3s server, public ingress, private DNS, observability, and etcd backups             |
| [`goldenrod`](nix/hosts/nixos/goldenrod/README.md) | k3s worker, media services, persistent storage, NFS, Garage, and application backups |

The nodes communicate over WireGuard. Tailscale provides private access, and
public services enter through Olivine. Workloads include Immich, Nextcloud,
Paperless, Pocket ID, Plex, Jellyfin, Servarr, CloudNativePG, Prometheus, Loki,
and Uptime Kuma.

Comin reconciles host configurations from `master`. Flux reconciles the
Kubernetes resources in `k8s/flux-system/` from the same branch. OpenTofu
manages Cloudflare DNS separately.

## Repository layout

```text
nix/
├── hosts/nixos/       Host configuration and hardware state
├── hosts/features.nix Shared lists of NixOS modules
└── modules/           One module per feature
k8s/                  Flux and application manifests
secrets/              SOPS-encrypted host secrets
keys/                 Public SOPS recipients
terraform/            OpenTofu configuration for Cloudflare DNS
docs/                 Service operations
```

`flake.nix` recursively imports the Nix files under `nix/`. Kubernetes secrets
live in `k8s/secrets/`.

Each shared feature has a named export. For example,
[`smartctl.nix`](nix/modules/smartctl.nix) exports `nixosModules.smartctl`.
Only [Goldenrod](nix/hosts/nixos/goldenrod/default.nix) selects it. Both
hosts select common features through [`features.nix`](nix/hosts/features.nix).
Use a feature directory for extra files, as in
[`wireguard-johto/`](nix/modules/wireguard-johto/), where the tunnel and
metrics modules share a peer list. See [`STYLE.md`](STYLE.md) for architecture
and module conventions.

## Development

Enter the pinned development shell with `nix develop`, or run `direnv allow` to
load it automatically. Then run:

```sh
nix fmt
nix flake check
```

Build each host affected by a Nix change:

```sh
nix build .#nixosConfigurations.olivine.config.system.build.toplevel
nix build .#nixosConfigurations.goldenrod.config.system.build.toplevel
```

Shared validation and metrics helpers come from the pinned dvnpkgs input.

After Kubernetes changes, run `just check-k8s`. For OpenTofu changes, run
`tofu -chdir=terraform init` on a fresh checkout, then run:

```sh
tofu -chdir=terraform fmt -check
tofu -chdir=terraform plan
```

Run `just` to list the other maintenance commands.

## Deployment

Commit and push validated changes, then let Comin and Flux reconcile `master`.
Run `just flux-status` to inspect the cluster through the `johto` context.

Review the OpenTofu plan before applying DNS changes. The B2 state backend does
not lock state, so never run concurrent applies.

The [observability runbook](https://github.com/devon-systems/infra/blob/master/docs/observability.md)
explains how to check metrics and logs.

## Secrets

Run `just sops-bootstrap` once per machine to derive your local age key from
your SSH key. Then edit secrets with SOPS:

```sh
just sops-edit tailscale.yaml
just sops-edit k8s/secrets/pg-shared-b2.sops.yaml
```

Direnv loads the encrypted Cloudflare and Backblaze credentials for OpenTofu.
After changing `keys/`, run `just sops-rekey`. Commit `.sops.yaml` and all
re-encrypted files together. Never commit decrypted secrets, private keys,
OpenTofu state, or saved plans.

Licensed under the [MIT License](LICENSE.md).
