# Yggdrasil

Yggdrasil is the repository I use to manage NixOS hosts and container workloads. Host configuration, Compose stacks, orchestration resources, and network policy are versioned together so changes to the running environment can be traced back to Git.

This README describes how the repository is organized and operated. It does not maintain a separate service inventory. The contents of `apps/` and `komodo/resources/` are the source of truth for what is deployed.

## Repository layout

| Path | Contents |
|---|---|
| `apps/` | Docker Compose stacks, grouped by target host |
| `komodo/infra/` | Compose definitions used to run the control plane and host agents |
| `komodo/resources/` | Servers, stacks, procedures, actions, and other resources imported by Komodo |
| `nixos/` | The Nix flake, host definitions, shared modules, and encrypted secret declarations |
| `tailscale/` | Tailnet access policy |
| `nixos-rebuild.sh` | Wrapper for NixOS installation and rebuilds |
| `komodo-infra-mgnt.sh` | Wrapper for starting and managing Komodo infrastructure |

## How it works

Each machine has a NixOS configuration under `nixos/hosts/` and a matching entry in `nixos/flake.nix`. Shared behavior belongs in `nixos/modules/` (feature modules, switched on per host) and `nixos/profiles/` (the common server VM base); host directories should contain only the differences needed by that machine.

Container stacks live under `apps/<host>/<stack>/`. A stack that is identical on every host it runs on lives once under `apps/common/<stack>/`, and each host registers it in its own Komodo file. Runtime configuration belongs in `compose.yaml`, while non-secret values belong in `stack.env`. Values that must not be committed are stored in Komodo and interpolated when a stack is deployed.

Komodo imports the declarations under `komodo/resources/`. The resource sync has deletion enabled, so removing a declaration from Git also removes that resource on the next sync. A scheduled procedure runs the sync every six hours, then deploys changed stacks carrying the `deploy` tag. Untagged stacks remain manually managed.

Host-to-host management traffic uses the Tailnet. Public ingress is handled by the gateway stack assigned to each relevant host. Stack secrets are kept in Komodo variables. The NixOS hosts have sops-nix wired up for secrets encrypted with age, but no host declares a secret yet.

## NixOS hosts

Clone the repository and enter it:

```bash
git clone https://github.com/Lumysia/Yggdrasil.git
cd Yggdrasil
```

Hosts that decrypt SOPS secrets need their age private key at `/var/lib/sops-nix/key.txt` with mode `0600`.

Install a new host whose disk has already been partitioned and mounted at `/mnt`:

```bash
./nixos-rebuild.sh --install <hostname>
```

Rebuild an existing host:

```bash
./nixos-rebuild.sh <hostname>
```

The wrapper also supports activating on the next boot and using a network proxy:

```bash
./nixos-rebuild.sh --boot <hostname>
./nixos-rebuild.sh --proxy http://proxy.example:8080 <hostname>
```

The server VMs update themselves every night: at about 04:00 local time they build `main` from GitHub and switch to it, and reboot (03:30–06:00) only when the kernel or initrd changed. Dependabot updates to `nixos/flake.lock` are merged automatically once CI has built every server, so a host only ever pulls a configuration CI already built. Run the wrapper once on a new host to turn this on. hq-nya-services also self-updates; from the mainland a run may fail to fetch, which changes nothing, and the next night retries. Check a host with `systemctl status nixos-upgrade` and `journalctl -u nixos-upgrade`.

If `<hostname>` is omitted, the script uses the current machine's hostname. Pull the repository first; `nixos/flake.lock` is updated through Dependabot pull requests, not on the hosts.

A host can also be built on another machine and activated over SSH, so it needs no clone and no access to GitHub or the binary cache:

```bash
nixos-rebuild switch --flake ./nixos#<hostname> --target-host <user>@<hostname> --sudo
```

If a switch goes wrong, boot the previous generation from the boot menu, or run `sudo nixos-rebuild switch --rollback`. Generations are kept for 14 days.

## Komodo infrastructure

Use the repository wrapper to manage the control plane or a host agent:

```bash
./komodo-infra-mgnt.sh up <variant> [hostname]
./komodo-infra-mgnt.sh ps <variant> [hostname]
./komodo-infra-mgnt.sh logs <variant> [hostname]
./komodo-infra-mgnt.sh down <variant> [hostname]
```

Run `./komodo-infra-mgnt.sh --help` for the accepted variants, commands, image-mirror option, and Compose argument forwarding. Host-specific environment files are stored under `komodo/infra/<variant>/host-env/`. Runtime data defaults to `komodo-data` next to the repository checkout and can be moved with `KOMODO_INFRA_DATA_DIR`. These Compose projects are started by hand with this script; Komodo does not deploy them.

After the control plane is running:

1. Add the variables referenced as `[[VARIABLE]]` in `komodo/resources/`.
2. Run the `Sync-Yggdrasil` resource sync.
3. Review the pending resource changes before executing the initial deployment.

## Validation

Check the Nix flake locally:

```bash
cd nixos
nix flake check
```

Render a Compose stack before deploying it:

```bash
cd apps/<host>/<stack>
docker compose config --quiet
```

CI runs `nix flake check` (which evaluates every host) and builds every server host whenever NixOS configuration changes. Compose and Komodo changes should still be rendered or parsed locally because they are not covered by that workflow.

## License

Licensed under the [GNU Affero General Public License v3.0](LICENSE).
