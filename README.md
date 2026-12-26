# QuickNote

One plain-text note that is always one key press away.

Press Control-Option-N in any app and your note opens on top of what you are doing. Write something down, press
Escape, and you are back where you were. There is only one note, so there is nothing to name and nothing to organize.

<img src="docs/note-dark.png" width="340" alt="The note, with a plan for the day and a packing list">

Free, for macOS 13 and later, on Apple silicon and Intel.

## Install

1. Download `QuickNote.dmg` from the [latest release](https://github.com/faalbane/quicknote/releases/latest).
2. Open it and drag QuickNote into Applications.
3. Open QuickNote. It lives in the menu bar and has no Dock icon.

Or with Homebrew: `brew install --cask faalbane/nextup/quicknote`

## Using it

- **Open the note** with the shortcut, the floating button on your screen or the icon in the menu bar. Right-click the
  button or the icon for the menu.
- **Keep it open** with the pin, for example while you copy a phone number into a form. Without the pin, the note
  hides when you click somewhere else.
- **Move it** by its top bar and pull a corner to change its size. It remembers both.
- **Find words** with Command-F. Command-plus and Command-minus change the text size.
- **Settings** (Command-comma) is where you change or turn off the shortcut, hide the floating button and let
  QuickNote open at login.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/settings-dark.png">
  <img src="docs/settings-light.png" width="460" alt="Settings for the shortcut, the floating button, the pin, opening at login and the text size">
</picture>

## Your note is a text file

    ~/Library/Application Support/QuickNote/note.txt

**It is not encrypted.** Whoever can use your account on this Mac can read it, and so can other apps. Do not keep
passwords in it.

QuickNote is careful with it:

- It saves while you type. When it cannot save, the note says "Not saved" in red, with the reason, until it works.
- Before the first change of a day it puts a copy in the `Backups` folder next to the note, and keeps the newest 14.
  "Earlier versions" in the menu opens that folder.
- You can change the file in another app. QuickNote picks that up when you open the note. If you changed the note in
  both places, it keeps the words in the window and saves the other version next to the note.
- It never writes over a file that it cannot read. When another app empties or damages the file while QuickNote is
  open, the words you had are saved next to it.

If you remove QuickNote, your note stays. Delete the folder above to remove that too.

## Privacy

Nothing leaves your Mac. There is no account, no sync and no tracking, and QuickNote never connects to the internet.
"Check for Updates…" and the links in its menu and settings open a page in your browser. It asks for no permissions.

## Build it yourself

You need Xcode 16 or later.

    swift test
    packaging/build_app.sh                # dist/QuickNote.app
    swift run QuickNote --demo            # made-up words, and your own note is left alone

[MIT license](LICENSE)

---

## Agent Onboarding & Contributor Reference

> **Agent Quick Start:** Read this `README.md` before editing code. See `AGENTS.md` and `CLAUDE.md` for universal contributor norms.

### Overview & Live Status
- **Repository:** `faalbane/quicknote` (Public, default branch `main`)
- **Primary Stack:** Swift / Apple macOS or iOS, Shell scripts
- **Live URLs / Domains:** Use only endpoints explicitly documented in this repository or its workflows (none fabricated).

### Repository Map
| Path | Role |
|---|---|
| `AppStore` | Mac App Store build and sandbox checks |
| `LICENSE` | Repository directory or file |
| `Package.swift` | Swift Package Manager manifest |
| `README.md` | Primary repository overview and agent onboarding |
| `Resources` | Repository directory or file |
| `SECURITY.md` | Documentation file |
| `Sources` | Swift package source files |
| `Tests` | Swift package test files |
| `docs` | Project documentation and design notes |
| `packaging` | Release packaging and smoke-check scripts |

### Local Setup & Verification
```bash
swift build
swift test
packaging/release.sh --dry-run
AppStore/check.sh
```

### Environment & Secrets (Names Only)
Never commit, print, echo, or paste real secret values.

**GitHub Actions Secret Names:**
- None currently configured in GitHub Actions secrets (`gh secret list` returned none).

**Detected Environment Variable Names:**
- None detected in top-level manifests or `.env.example`.

### CI/CD, Deployment & Rollback
- `appstore.yml` (App Store version): triggers on push, pull_request.
- `ci.yml` (CI): triggers on push, pull_request.
- **Rollback:** Never force-push `main`. Roll back by reverting the offending commit on `main` (`git revert --no-edit <sha> && git push origin main`).

### Persistent State Guardrails & Contributor Rules
- Never commit `.env` files, API keys, credentials, or production user data.
- Keep persistent state outside deploy/build output directories when deploying to hosts or VMs.
- Run local verification checks before pushing, and update this `README.md` whenever architecture, commands, workflows, or env/secret names change.
- Keep documentation and user-facing text free of em dashes and en dashes.
