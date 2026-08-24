# Sweep for Omarchy

A bar widget that shows how much disk you can reclaim — orphaned packages, the
pacman package cache, and AUR build clones — and cleans them up from a panel,
with a confirmation click and a polkit password prompt standing between you
and every deletion.

Nothing is deleted automatically. Ever.

![preview](preview.png)

## What it shows

The bar chip (broom + total) appears in the **center** section of your
Omarchy bar. It is dimmed when there is nothing to sweep and refreshes every
15 minutes.

| Chip | Meaning |
|------|---------|
| ` 9 GiB` | 9 GiB of reclaimable disk found |
| dimmed broom | nothing to sweep |

Click the chip to open the panel:

| Section | Detected by | Cleaned with |
|---------|-------------|--------------|
| Orphaned packages | `pacman -Qtdq` (+ `expac` for sizes/repos) | `pkexec pacman -Rns --noconfirm` (per package or all) |
| Pacman cache | size of `/var/cache/pacman/pkg` | `pkexec paccache -rk2` (keep 2 versions) or `pkexec paccache -ruk0` (drop uninstalled) |
| AUR build cache | size of `~/.cache/yay` | plain `rm -rf` — user-owned, no password needed |

Every clean button uses a two-click **arm → confirm** pattern: the first click
turns it into `SURE?`, the second click runs it. The arm expires after 4
seconds. Privileged operations go through `pkexec`, so Omarchy's polkit agent
asks for your password the first time.

## Requirements

- Omarchy (Quickshell-based shell)
- `expac` — package sizes for the orphan list
- `pacman-contrib` — provides `paccache` (installed by default on Omarchy)
- `yay` or `paru` for the AUR cache section to have something to show (any
  helper that builds in `~/.cache/yay`)

All detection commands run unprivileged and read-only.

## Install

From a terminal:

```bash
omarchy plugin add https://github.com/repoleved08/omarchy.sweep.git --enable
```

You will be asked which bar section to place it in (center is the default).
The chip appears immediately; no shell restart needed.

Manual install, if you prefer to review first:

```bash
git clone https://github.com/repoleved08/omarchy.sweep.git \
  ~/.config/omarchy/plugins/norman.sweep
omarchy plugin enable norman.sweep
omarchy bar move norman.sweep --section center
```

## Usage

- **Click the broom** — open/close the panel
- **Remove** (trash icon per orphan) — remove a single orphaned package
- **Remove all** — remove every orphan at once
- **Keep 2 versions** — prune old package versions, keeps the newest two
- **Drop uninstalled** — remove cached packages that are no longer installed
  (usually the big win)
- **Clear** — wipe AUR build clones; safe, they are re-cloned on next build
- **Escape** — closes the panel

The panel rescans every time it opens, and the chip rescans after every
cleanup and every 15 minutes.

## Removal

```bash
omarchy plugin disable norman.sweep   # keep files, take it off the bar
omarchy plugin remove norman.sweep    # delete the plugin entirely
```

Removing the plugin restores nothing else — it never writes to your shell
configuration while running, so there is nothing to clean up.

## Safety notes

- Plugins run unsandboxed inside the Omarchy shell process with your user
  permissions. Review the code before installing — it is short on purpose.
- Root actions are limited to exactly three commands, always through polkit:
  `pacman -Rns`, `paccache -rk2`, `paccache -ruk0`.
- Package names are validated against `^[A-Za-z0-9][A-Za-z0-9@._+-]*$` before
  being passed to pacman.
- The AUR cache clear only ever touches `~/.cache/yay`.
- Orphans are computed with `pacman -Qtdq`; if you want to keep one, mark it
  explicit instead (`sudo pacman -D --asexplicit <pkg>`) and it disappears
  from the list.

## Known limitations

- The orphan list does not show packages pulled in by `makepkg`-style local
  builds differently from any other dependency orphan.
- The pacman cache size is the whole cache directory; the "reclaimable" chip
  number therefore includes cache that `-rk2` would legitimately keep.
- Scan interval is fixed at 15 minutes.
- The journal, trash, and user-cache sections from the roadmap are not
  implemented yet.

## License

MIT — see [LICENSE](LICENSE).
