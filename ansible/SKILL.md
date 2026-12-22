---
name: ansible
description: >
  Ansible workflow for infrastructure.sramkovi.family. Use this skill whenever
  the user works with Ansible playbooks, roles, inventory, Molecule tests, or
  the deploy script. Also trigger when adding a new role, modifying tasks,
  updating defaults, writing handlers or templates, or running/debugging
  Molecule. Always use this skill for anything touching the infrastructure repo.
---

# Ansible Skill

Repo: `~/Dev/infrastructure.sramkovi.family` (`srameko/infrastructure.sramkovi.family`).
Read its `CLAUDE.md` (Molecule and CI rules) and the relevant part of `README.md` first.
They win over this skill.

## Hosts

The inventory (`inventories/production/hosts.yml`) and `README.md` say which hosts exist and what
runs on them. The hosts differ, and some roles are switched off per host. Check the host's variables
before assuming a role applies, and write tasks that work on both Ubuntu and Debian.

This skill lives in a **public** repository: keep host details, addresses and known gaps out of it.

## Running

Secrets come from a 1Password Environment through `op run`; nothing is written to the repo.

```bash
export OP_ENVIRONMENT_ID=<id>
scripts/deploy-env.sh <node> --check --diff        # dry run, always first
scripts/deploy-env.sh <node> --tags ssh
PLAYBOOK=update scripts/deploy-env.sh <node>       # updates only, backup node first
ansible-playbook playbooks/home.sramkovi.family.yml --check --diff   # home host, no secrets
```

- For the DNS nodes always use `deploy-env.sh`, never `ansible-playbook` directly.
- The user signs in to 1Password and sets the ID. Never ask for secret values.
- Run without `--check` only when the user says so. These are live DNS servers.
- Hardening tags: `ssh`, `sysctl`, `users`, `updates`. Other tags: `grep -rn tags: roles playbooks`.
- `host_key_checking` is on. Never disable it to get around a key error.

## Testing

Every role has a Molecule scenario (`roles/<role>/molecule/default`) and its own workflow
`.github/workflows/molecule-<role>.yml`. Idempotence is mandatory.

Docker, Molecule and ansible-lint are not installed on the user's Mac. Locally only
`ansible-playbook --syntax-check` is available; the real test is CI on the PR. Say so
instead of claiming the role was tested.

The test container is bare `ubuntu:22.04`. Do not switch to a systemd community image.
Roles using `apt` need `prepare.yml`, and service tasks and handlers need the
`<role>_manage_service` guard (details in the repo's `CLAUDE.md`).

## Adding a role

1. `defaults`, `tasks`, `handlers`, `templates`, `meta`, prefixing variables with the role name.
2. Molecule scenario copied from a similar role.
3. Workflow copied from `molecule-base.yml`: change the role name and **both** `paths` lists.
   Actions stay SHA-pinned and Harden-Runner stays first.
4. Add the role to the playbook, with a `<role>_enabled` switch if it is not for every host.
5. README: role status table and repository layout.
