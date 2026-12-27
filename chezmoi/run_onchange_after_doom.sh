#!/bin/sh
# Keep failures retryable without repeating unrelated configuration.
set -eu

emacs_dir="$HOME/.config/emacs"
doom="$emacs_dir/bin/doom"
if [ ! -e "$emacs_dir" ] && [ ! -L "$emacs_dir" ]; then
  git clone --depth 1 https://github.com/doomemacs/doomemacs "$emacs_dir"
elif [ ! -x "$doom" ] || [ ! -f "$emacs_dir/.doom" ]; then
  echo "Leaving existing Emacs directory alone: $emacs_dir" >&2
  exit 0
fi

# A clone can survive an interrupted install. Resume package setup.
if [ -f "${DOOMDIR:-$HOME/.config/doom}/init.el" ]; then
  exec "$doom" sync --env
else
  exec "$doom" install --env
fi
