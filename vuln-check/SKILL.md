---
name: vuln-check
description: >
  Find out whether a newly published vulnerability affects the user's own repositories, container
  images, home stack, servers or websites, and what has to be updated, rebuilt or redeployed. Use this
  skill whenever the user mentions a CVE, a security release or a compromised package or action and
  asks whether it concerns them ("týká se mě to?", "nemám někde zranitelné PHP?", "bude potřeba
  rebuild?"), or asks to check all repositories for a component or version.
---

# Does this vulnerability affect me?

Read-only. Result: a verdict per place, then the smallest action for each. Fix only after the user agrees.

## 1. Pin down the vulnerability

From the vendor advisory or release notes, then NVD, GHSA or CISA KEV. Not from memory, and not from a
single blog. Write down: affected and fixed versions per branch, the conditions needed (feature,
configuration, exposure), whether it is exploited. If sources disagree or the CVE cannot be found, say so.

A public CVE number may be searched online. Customer names, incident data and IOCs may not: opsec skill.

## 2. Search where the component really runs

List repositories fresh each time: `gh repo list --limit 500` (the default is only 30) and
`glab api 'projects?owned=true&per_page=100' --paginate`. Compare the count with the number searched.
Include an organization only when the user asks for "all" or names it.

`gh search code` covers default branches only and misses some files, so an empty result is not proof.
For a reliable answer make shallow clones into the scratchpad (`git clone --depth 1`, about 6 in
parallel), and do not run anything from them. Local clones in `~/Dev` may be behind: `git fetch` and
search the remote branch.

| Where | What to look for |
|---|---|
| Images | `Dockerfile*`, `Containerfile*`, compose files, `stack.env`: base images **including what they contain** |
| Dependencies | lockfiles first, then manifests; also transitive packages |
| CI | `.github/workflows`, `.gitlab-ci.yml`: actions, images, tool versions |
| Servers | Ansible roles and variables; the installed version is known only on the host |
| Hosted websites | runtime is managed by the hosting provider, the repository does not show it |

Searching for a bare name gives a lot of noise. Start with the files above, skip `vendor/` and `node_modules/`.

An image tag does not tell the version inside. Check the image's release notes, or on the host
`docker image inspect` and the version command in the container. Commands on servers only with the
user's approval; otherwise give them the command.

## 3. Decide per place

- **Affected**: vulnerable version is present and the conditions are met
- **Present, not exploitable**: say which condition is missing
- **Not affected**: with the version that proves it
- **Unknown**: what could not be verified and how to find out

Never turn "not found in the repositories" into "you are safe".

## 4. Action

| Situation | Action |
|---|---|
| Third-party image, fixed tag published | bump the tag and digest, redeploy |
| Own image on a floating base tag | rebuild with a fresh pull **after** the base image is fixed, then redeploy |
| Own image on a pinned base | bump tag and digest, rebuild, redeploy |
| Dependency | update the lockfile, run tests |
| Compromised package or action | also check whether it ran in CI and rotate the secrets that job could read |
| Hosting provider | check the version in its administration or ask support |
| No fix yet | mitigation from the advisory, and what to watch |

Check first whether a Dependabot or Renovate PR already does it (repo-triage skill).

## Report

Verdict in the first sentence. Then the affected places with links and actions, then what is not
affected in one line, then how many repositories were searched and what was not verified. Cite the advisory.
