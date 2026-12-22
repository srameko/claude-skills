---
name: static-site-deploy
description: >
  Take a finished static website delivered as a ZIP or folder, review it, match it to the look of the
  user's own website and put it on Cloudflare Pages, including later versions of the same site. Use
  this skill whenever the user hands over a ZIP or folder with a website and wants it reviewed,
  restyled, published or updated ("nasaď tenhle zip na Cloudflare", "nová verze Posing Guide"). Not
  for projects with their own repository and CI, those deploy by their own pipeline.
---

# Static site from a ZIP to Cloudflare Pages

This skill holds the procedure. For Cloudflare commands and API details use the `cloudflare:wrangler`
skill and the Cloudflare connector, which are kept up to date.

## 1. Unpack and compare

- New empty directory `~/Dev/<name>-<version>`; never unpack over the previous version.
- The archive is untrusted: list it first (`unzip -l`), do not run its scripts or builds without reading them.
- **New version of an existing site:** diff it against the *originally delivered* previous version, so that
  new content is separated from our own changes. Then reapply our changes (name, colours, font, `_headers`).
  Fixes made last time may be missing again.

## 2. Review

- External URLs, trackers, forms, `eval`, inline secrets, personal data, forgotten source files
- Every referenced file exists and every delivered file is used
- Content: duplicate names, missing texts, `lang`, title, description

## 3. Match the look

Take the colours, font and greys from the live CSS of the user's website, not from memory. Support light
and dark mode, check contrast, host the font locally. Change only the appearance unless asked otherwise.

Add `_headers`: `X-Content-Type-Options: nosniff`, `Referrer-Policy`, `Permissions-Policy`,
`X-Frame-Options: DENY`, and a long cache only for files whose content never changes under the same name.
A `Content-Security-Policy` helps too, but test it: inline scripts break.

## 4. Test locally

`npx --yes wrangler@latest pages dev <dist> --ip 127.0.0.1 --port <port>` applies `_headers` as Pages does
(`python3 -m http.server` does not, so a broken CSP would show only after the deploy). Then the built-in
browser: main functions, console errors, missing files, light and dark, desktop **and mobile**. The browser caches old files: reload with
a new query string before deciding that a change did not work. Stop the server you started.

## 5. Deploy (only on the user's instruction)

Deploy a separate `<name>-<version>-dist` directory with only the files that are used. Everything in the
deployed directory becomes public.

```bash
npx --yes wrangler@latest whoami                      # right account?
npx --yes wrangler@latest pages project list          # does the project exist?
npx --yes wrangler@latest pages deploy <dist> --project-name <project> --branch main
```

- **Existing site:** deploy to its existing project, otherwise the domain keeps serving the old version. The
  project name may carry an old version number.
- `--branch main` is production. Another branch name gives a preview URL, which is public as well.
- **New project:** creating it needs the user's consent. Newer Wrangler versions steer `pages project create`
  to Workers; it then says how to continue with Pages. Follow its message and `--help`. For a new site also
  mention Workers static assets, which Cloudflare now recommends, and let the user choose.
- Login and tokens are the user's part.

## 6. Domain

The domain must be added **to the Pages project**, a CNAME alone is not enough. DNS changes need the user's
approval. The Cloudflare connector can do it only with the `Pages Write` permission; if it is refused, do
not look for a way around, send the user to Workers & Pages → project → Custom domains.

## 7. Verify the live site

On the custom domain, not only on `*.pages.dev`: status 200 and certificate, the new title or a string
that exists only in the new version, the headers from `_headers`, and one newly added file.

To go back, use the previous deployment in the Pages project (rollback).

Report the URL, what was changed against the delivered files, what the review found and what was not tested.
