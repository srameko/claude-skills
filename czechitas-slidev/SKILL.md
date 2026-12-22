---
name: czechitas-slidev
description: >
  Creating and converting presentations for Czechitas Digital Academy: Cybersecurity
  courses using the Slidev template. Use this skill whenever the user wants to create
  a new Czechitas presentation, convert a PPTX to Slidev format, add slides or sections,
  update course content, or sync a course repo with the template. Also trigger when the
  user mentions Czechitas, Slidev, course slides, Digital Academy, or GitHub Pages
  deployment of a presentation. Always use this skill — even for small edits — to
  ensure brand and structure consistency.
---

# Czechitas Slidev Skill

## Template Repository
`https://github.com/srameko/czechitas-cybersecurity-slidev-template`

**Read the template's `CLAUDE.md` first.** It is the authoritative reference for layouts, components,
CSS classes, slide skeletons and sync steps, and it wins over this skill:

```bash
gh api repos/srameko/czechitas-cybersecurity-slidev-template/contents/CLAUDE.md --jq .content | base64 -d
```

This skill is only for **Czechitas** decks (English, GitHub). Ondřej's personal decks (Czech, GitLab)
use a different template with its own `CLAUDE.md`.

---

## Key Rules

- **NEVER modify `theme/`** — shared Czechitas brand, always copy verbatim from template
- **`public/ondrej.png`** must always be present — never rename or delete
- Slide content is always in **English**
- Replace `REPO_NAME` in `package.json` and `deploy-slides.yml` before first deploy
- Replace the feedback form URL with the real one for the course
- Repo must be **public** and GitHub Pages enabled (Settings → Pages → GitHub Actions)

---

## Workflow: Create New Presentation

1. Clone template repo or create new repo from it
2. Replace `REPO_NAME` in:
   - `package.json` — `name` field and `build` script base path
   - `.github/workflows/deploy-slides.yml` — PDF export step
3. Update `slides.md` — title, author, date, bio details
4. Create section files in `slides/` — follow `NN-name.md` naming
5. Add images to `public/`
6. Enable GitHub Pages: Settings → Pages → Source → GitHub Actions
7. Push to `main` — CI builds, exports PDF, deploys to Pages

---

## Workflow: Convert PPTX to Slidev

The source PPTX will be in the repository. Steps:

1. Read the PPTX structure — extract slides, titles, content, speaker notes
2. Map PPTX slide types to Slidev layouts:
   - Title slide → `cover`
   - Section divider / chapter title → `section`
   - Content with image → `image-right` (2:3, the image side is wider)
   - Text-only content → `default`
   - Final slide → `center`
3. Convert bullet points, tables, and text verbatim into Markdown
4. Replace any visual elements (icons, diagrams) with appropriate HTML utility
   classes (`icon-grid`, `callout`) or describe what image is needed in `public/`
5. Produce `slides.md` + individual files in `slides/`
6. List any images that need to be added to `public/` manually

---

## Deploy

Push to `main` builds the deck, exports the PDF and deploys to GitHub Pages. Actions in the template
are SHA-pinned with Harden-Runner; copy `deploy-slides.yml` from the template and never replace the
SHAs with tags. A push to `main` publishes, so do it only when the user says so.

- Deck: `https://srameko.github.io/<repo-name>/`
- PDF: `https://srameko.github.io/<repo-name>/<repo-name>.pdf`

Older course repos (`forensics-101`, `cybersecurity-for-testing`) may still use tag-pinned actions.
When working in them, propose syncing with the template.

---

## Common Issues

- **Image not showing** — paths start with `/image.png`, no `public` prefix
- **bio without QR** — omit `::qr::` slot, layout handles it gracefully
- **REPO_NAME not replaced** — breaks build and PDF export
- **Deploy 404** — repo is private or Pages not enabled
- **PDF export failing** — do not add `playwright install-deps`; `playwright-chromium` in devDependencies is sufficient
- **Wrong layout** — chapter dividers use `section`, not `subtitle`
- **`RolldownError: Illegal '/' in tags`** — a link typed as `[text]{url)` instead of `[text](url)`; it breaks the whole deck
