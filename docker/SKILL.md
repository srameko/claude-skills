---
name: docker
description: >
  Docker Swarm stack management for docker.home.ondrejsramek.cz. Use this skill
  whenever the user works with Docker Compose stacks, adds or updates services,
  manages secrets, updates image versions, works with Traefik, Graylog, or any
  service in the home stack. Also trigger for Docker networking, volumes, logging,
  or CI lint/scan workflows. Always use this skill for anything touching the
  docker repo.
---

# Docker Skill

Repo: `~/Dev/docker.home.ondrejsramek.cz` (`srameko/docker.home.ondrejsramek.cz`).
The repo is the source of truth: read `README.md`, `stack.env` and the compose file
before a change. This skill holds only the conventions that are easy to get wrong.

## Layout

- `stacks/<stack>/dckr-cmps.yml`: one Portainer stack per directory. `home` runs
  Traefik, AdGuard, Graylog with its databases, and netatmo-to-zivyobraz. `inventory`
  (Dependency-Track) may still be on its own branch; check `ls stacks/`.
- `stack.env`: image versions.
- The host itself (Cockpit, Traefik file-provider routes) belongs to the
  infrastructure repo, see the ansible skill.

## Deployment

- Target: a single Raspberry Pi 5 (`linux/arm64`), Swarm manager. Check that a new
  image has an arm64 manifest.
- **Portainer deploys from Git.** Do not run `docker stack deploy` by hand and do not
  suggest it as the normal path. Deploy only when the user says so.
- Keep the stack name `home`: it prefixes the network and volume names.
- Docker is not installed on the user's Mac. Compose validation runs in CI, so say
  when a change has not been validated locally.

## Conventions

**Versions**: the compose file uses `${VAR:-default}` and `stack.env` carries the same
value. Change **both**, or a missing env file silently deploys the old version.

**Secrets**: external Swarm secrets only, never values in compose or `stack.env`. They
must exist before the deploy. The way to read them differs per image, so check its docs:
- most images: `VAR_FILE=/run/secrets/NAME`
- Graylog: `GRAYLOG_PASSWORD_SECRET__FILE`, with a **double** underscore
- Dependency-Track: `$${file::/run/secrets/NAME}` (doubled `$` against interpolation)

**Networks**: `proxy` is external and only for services Traefik routes to. Databases stay
on a stack-internal overlay.

**Volumes**: bind mounts under `/volume1/docker/<service>/`. The directory must exist on
the Pi with the right owner before the deploy. Swarm does not create it.

**Logging**: new services use the `local` driver with `max-size: "10m"`, `max-file: "5"`.
Only Traefik sends GELF to Graylog.

**Swarm**: use `deploy:` (`restart_policy`, `placement`), not `restart:`; no `init: true`.
Escape `$` as `$$` in inline scripts.

**Traefik labels** go under `deploy.labels`:
```yaml
- "traefik.enable=true"
- "traefik.swarm.network=proxy"
- "traefik.http.routers.<n>.rule=Host(`<sub>.home.sramkovi.family`)"
- "traefik.http.routers.<n>.entrypoints=websecure"
- "traefik.http.routers.<n>.tls=true"
- "traefik.http.routers.<n>.tls.certresolver=le"
- "traefik.http.services.<n>.loadbalancer.server.port=<port>"
```
For LAN-only services add an `ipallowlist` middleware (pattern in the `inventory` stack).

## Adding a service

1. Version in `stack.env` and as the default in compose.
2. Service, network, volume, logging and secrets as above.
3. README: service table, required secrets and directories to create on the Pi.
4. DNS record for the new hostname, unless a wildcard covers it.
5. New stack file: add it to the validation loop in `.github/workflows/lint.yml`.

## CI

- `lint.yml`: `docker stack config` with the same Docker version as the Pi, plus Trivy
  (secret, misconfig). Bump the image tag and digest together with the Pi.
- `trufflehog.yml`, `zizmor.yml`; Dependabot with auto-merge of patch and minor updates.
- Harden-Runner was removed here on purpose. Do not add it back.
