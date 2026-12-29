;; -*- no-byte-compile: t; -*-
;;; $DOOMDIR/packages.el

;; To install a package with Doom you must declare them here and run 'doom sync'
;; on the command line, then restart Emacs for the changes to take effect -- or
;; use 'M-x doom/reload'.


;; To install SOME-PACKAGE from MELPA, ELPA or emacsmirror:
;(package! some-package)
;
(package! prettier)
;; Xenodium agent-shell
(package! shell-maker)
(package! acp)
(package! agent-shell)


(package! colorful-mode)
(package! comet-trail)

;; COPILOT SETUP
(package! copilot
  :recipe (:host github :repo "copilot-emacs/copilot.el" :files ("*.el")))
(package! go-mode)
(package! eldoc-box)
(package! terraform-ts-mode
  :recipe (:host codeberg :repo "ccbash-oss/terraform-ts-mode"))
(package! slack :recipe (:host github :repo "emacs-slack/emacs-slack"))
;; au-themes (requires ef-themes + modus-themes)
(package! modus-themes)
(package! ef-themes)
(package! au-themes
  :recipe (:host github :repo "szymonwilczek/au-themes" :files ("*.el")))
;; Built-in eglot 1.17 can't parse jdtls's relative file-watch patterns.
;; (package! eglot :pin "ccafb209bf81d9aee5702e500eecdcd47f2fa724")
;; Newer flymake disables eglot 1.23's backend as untrusted content.
;; (package! flymake :pin "672e657179adb5da1fd2302cdbe14b07e05518eb")

;; Packages formerly installed via package.el (`:ensure'/`package-initialize').
;; Declared here so straight.el manages them instead of package.el's parallel
;; .local/elpa tree.
(package! exec-path-from-shell)
(package! dape)
(package! jinja2-mode)
(package! ghostel)
(package! evil-ghostel)
(package! consult-ghostel)

(package! qml-ts-mode
  :recipe (:host github :repo "xhcoding/qml-ts-mode"))

;; Void Linux (non-evil, Xenodium-style theme & modeline)
(when IS-LINUX
  (package! materialized-theme
    :recipe (:host github :repo "xenodium/emacs-materialized-theme"))
  (package! moody)
  (package! minions))
;; To install a package directly from a remote git repo, you must specify a
;; `:recipe'. You'll find documentation on what `:recipe' accepts here:
;; https://github.com/radian-software/straight.el#the-recipe-format
;(package! another-package
;  :recipe (:host github :repo "username/repo"))

;; If the package you are trying to install does not contain a PACKAGENAME.el
;; file, or is located in a subdirectory of the repo, you'll need to specify
;; `:files' in the `:recipe':
;(package! this-package
;  :recipe (:host github :repo "username/repo"
;           :files ("some-file.el" "src/lisp/*.el")))

;; If you'd like to disable a package included with Doom, you can do so here
;; with the `:disable' property:
;(package! builtin-package :disable t)

;; You can override the recipe of a built in package without having to specify
;; all the properties for `:recipe'. These will inherit the rest of its recipe
;; from Doom or MELPA/ELPA/Emacsmirror:
;(package! builtin-package :recipe (:nonrecursive t))
;(package! builtin-package-2 :recipe (:repo "myfork/package"))

;; Specify a `:branch' to install a package from a particular branch or tag.
;; This is required for some packages whose default branch isn't 'master' (which
;; our package manager can't deal with; see radian-software/straight.el#279)
;(package! builtin-package :recipe (:branch "develop"))

;; Use `:pin' to specify a particular commit to install.
;(package! builtin-package :pin "1a2b3c4d5e")


;; Doom's packages are pinned to a specific commit and updated from release to
;; release. The `unpin!' macro allows you to unpin single packages...
;(unpin! pinned-package)
;; ...or multiple packages
;(unpin! pinned-package another-pinned-package)
;; ...Or *all* packages (NOT RECOMMENDED; will likely break things)
;(unpin! t)
