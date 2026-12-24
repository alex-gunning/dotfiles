# Dotfiles

##### Only clone using the following so that encrypted files are decrypted.

1. Make sure `DOTFILES_ENCRYPTION_KEY` is available in the shell environment.
2. ```git clone --config filter.sensitive.clean="./git-filters/clean.sh %f" --config filter.sensitive.smudge="./git-filters/smudge.sh %f" git@github.com:alex-gunning/dotfiles.git```
3. Run `./bootstrap.sh` to bootstrap a new OSX environment.

##### chezmoi (macOS + Void Linux)

The bootstrap has been converted to chezmoi templates and lives in this
same repo. `.chezmoiroot` tells chezmoi to read its source state from
the `chezmoi/` subdirectory, so the existing layout (and the legacy
`bootstrap.sh`) is untouched:

- `chezmoi/run_onchange_before_install-packages.sh.tmpl` — package installs:
  Homebrew/casks on macOS, `xbps` (+ a few upstream installers) on Void,
  selected via `.chezmoi.os` / `.chezmoi.osRelease.id`.
- `chezmoi/run_onchange_after_configure.sh.tmpl` — fzf fish bindings,
  Vundle, Emacs (source build on macOS, distro package on Void), Doom,
  the not-yet-migrated symlinks, default shell, Maven plugin, git alias.

New machine, one line (clones this repo as `user/dotfiles`):

```
sh -c "$(curl -fsLS https://get.chezmoi.io)" -- init --apply alex-gunning
```

Or from an existing checkout of this repo:

```
chezmoi init --source ~/Public/dotfiles/chezmoi
chezmoi diff
chezmoi apply
```

Notes:

- Templates/scripts re-run on `chezmoi apply` only when their content
  changes (`run_onchange_`); edit the `.tmpl` files to add packages.
- macOS-only items (casks, `xcode-select`, LaunchAgents key remapping,
  Emacs source build, tarts/tdx) are skipped on Void, and vice versa.
- The clone above does not pass the `filter.sensitive.*` config from
  step 2, so it is only equivalent while the `filter=sensitive`
  attributes in `.gitattributes` remain commented out.
