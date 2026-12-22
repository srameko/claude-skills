---
name: system-hardening
description: >
  System hardening for Ubuntu and Debian servers following NIST and CISA guidelines.
  Use this skill whenever the user works on server hardening, SSH configuration,
  sysctl tuning, firewall rules (UFW), fail2ban, user management, or any
  security configuration of the DNS nodes or the Raspberry Pi.
  Also trigger when reviewing or improving the hardening Ansible role, or when
  checking compliance against NIST SP 800-53 or CISA hardening guides. Always use
  this skill for security configuration work.
---

# System Hardening Skill

Hardening is applied by Ansible from `~/Dev/infrastructure.sramkovi.family`. See the
ansible skill for hosts and deployment. **Never fix a server by hand** when a role
manages the setting: the next deploy would overwrite it.

## Where the current values are

Read these instead of relying on values remembered from elsewhere:

| Area | Source of truth | NIST SP 800-53 |
|---|---|---|
| SSH, sysctl, admin user, unattended upgrades | `roles/hardening/defaults/main.yml` | AC-6, IA-2, SC-8, SC-5, AC-2, SI-2 |
| Firewall, Docker behind UFW | `roles/ufw/defaults/main.yml` | SC-7 |
| Failed login bans | `roles/fail2ban/defaults/main.yml` | AC-7 |
| Per-host differences | `inventories/production/hosts.yml` | |

## Rules that must not regress

**SSH**
- ed25519 only, for host and user keys. Key-only login, no root.
- Key exchange is hybrid post-quantum, chosen by the detected OpenSSH version. Do not
  replace the logic with a fixed list.
- One managed drop-in, `00-hardening.conf`. sshd uses the **first** value of a keyword, so
  a file that sorts earlier silently wins.
- Validate with `sshd -t` and apply with a reload, never a restart.
- Before a change keep a second session open and confirm the login user has an ed25519 key.

**Firewall**
- Default deny incoming. On cloud hosts the provider's firewall must allow the
  port too.
- Docker publishes ports past UFW. On Docker hosts keep `ufw_docker_integration` on and
  allow ports through `ufw_route_rules` (the **container** port, not the host port).

**sysctl**
- Do not set `net.ipv4.ip_forward=0` on a Docker host, it breaks container networking.

## Proposing improvements

Compare the role with the NIST/CISA guidance and propose what is missing. Test on the backup node
before the primary. Keep the list of gaps in the private repo, never in this public one.

## New server checklist

- [ ] Host key fingerprint verified by hand and pinned in `hosts.yml`
- [ ] Login user has an ed25519 key
- [ ] `--check --diff` reviewed
- [ ] `sudo sshd -T` shows the expected algorithms and `AllowUsers`
- [ ] `sudo ufw status verbose` matches; open ports checked from outside
- [ ] fail2ban `sshd` jail active, unattended upgrades enabled
- [ ] No unneeded services: `systemctl list-units --type=service --state=running`
