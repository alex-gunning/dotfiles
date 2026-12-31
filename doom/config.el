;;; $DOOMDIR/config.el -*- lexical-binding: t; -*-

;; Place your private configuration here! Remember, you do not need to run 'doom
;; sync' after modifying this file!
;; NOTE: Doom manages packages with straight.el, NOT package.el. Never call
;; `package-initialize' or set `package-archives'/`package-archive-priorities'
;; here -- doing so builds a parallel tree under .local/elpa and lets Emacs's
;; stale built-in packages (notably `transient') shadow the versions Doom
;; builds, which breaks Magit. Declare packages in packages.el via `package!'.
(add-to-list 'auto-mode-alist '("\\.yml\\'" . yaml-mode))
(add-to-list 'auto-mode-alist '("\\.yaml\\'" . yaml-mode))

(use-package! exec-path-from-shell
  :demand t
  :config
  (add-to-list 'exec-path-from-shell-variables "JAVA_HOME")
  (exec-path-from-shell-initialize))

;; Uncomment to switch on emacs debugger.
;;(setq debug-on-error t)

;(require 'yaml-mode)
;(require 'graphql-mode)
;(require 'graphql-doc)
;(require 'hcl-mode)
(require 'nerd-icons)
(require 'git-modes)
(when (modulep! :editor evil)
  (require 'treemacs-evil))
(add-to-list 'auto-mode-alist '("\\.tf\\'" . terraform-mode))
(set-tree-sitter! 'terraform-mode 'terraform-ts-mode 'terraform)
(setq terraform-ts-format-on-save nil)
(add-to-list 'auto-mode-alist '("\\.kt\\'" . kotlin-mode))
(require 'dockerfile-mode)
(setq confirm-kill-emacs nil)

;; Custom Keys - Void
(keymap-global-set "C-s" #'save-buffer)
(keymap-global-set "s-s" #'save-buffer)
(keymap-global-set "s-/" #'comment-line)
(keymap-global-set "C-/" #'comment-line)
(keymap-global-set "C-," #'evil-goto-definition)

;; Terminal
(setenv "NO_COLOR" nil) ;; Force allow-colours.

;; Forge Config
(setq auth-sources '("~/.authinfo"))

;; emacs-slack — get creds with M-x slack-refresh-token, store in ~/.authinfo, then M-x slack-start
(defun my/slack-register-mambu ()
  "Register the Mambu Slack team from ~/.authinfo.
Needed entries:
  machine mambu.slack.com login alexander.gunning@mambu.com password \"xoxc-…\"
  machine mambu.slack.com login alexander.gunning@mambu.com^cookie password \"xoxd-…\""
  (interactive)
  (let ((token (auth-source-pick-first-password
                :host "mambu.slack.com"
                :user "alexander.gunning@mambu.com"))
        (cookie (auth-source-pick-first-password
                 :host "mambu.slack.com"
                 :user "alexander.gunning@mambu.com^cookie")))
    (unless (and token (> (length token) 0))
      (user-error "No Slack token in ~/.authinfo — run M-x slack-refresh-token first"))
    (slack-register-team
     :name "mambu"
     :default t
     :token token
     :cookie cookie
     :full-and-display-names t)))

(use-package! slack
  :commands (slack-start slack-register-team slack-refresh-token my/slack-register-mambu)
  :custom
  (slack-buffer-emojify t)
  (slack-prefer-current-team t)
  ;; Do NOT register a team in :config — a missing token signals
  ;; ":token is required" and blocks slack-refresh-token from running.
  )

(after! slack
  (map! :map (slack-message-buffer-mode-map
              slack-thread-message-buffer-mode-map
              slack-message-compose-buffer-mode-map)
        "C-c e" #'slack-emoji-dwim))

;; Slack-only buffer switcher with preview: SPC o S, or `s SPC' inside consult-buffer.
(defvar my/slack-buffer-modes '(slack-mode slack-buffer-mode slack-info-mode)
  "Modes (and derivatives) of Slack room, DM, thread and listing buffers.
Compose/edit buffers are left out.")

(defvar my/consult-slack-source
  `( :name     "Slack"
     :narrow   ?s
     :category buffer
     :face     consult-buffer
     :history  buffer-name-history
     :state    ,#'consult--buffer-state
     :items    ,(lambda ()
                  (consult--buffer-query :sort 'visibility
                                         :mode my/slack-buffer-modes
                                         :as #'consult--buffer-pair))))

(defvar my/consult-slack-source-hidden
  `(:hidden t ,@(copy-sequence my/consult-slack-source)))

(defun my/consult-slack-buffer ()
  "Switch to a Slack buffer, previewing candidates."
  (interactive)
  (require 'consult)
  (unless (consult--buffer-query :mode my/slack-buffer-modes)
    (user-error "No Slack buffers open — M-x slack-start, then open a channel"))
  (consult--multi '(my/consult-slack-source)
                  :require-match t
                  :prompt "Slack buffer: "
                  :history 'consult--buffer-history
                  :sort nil))

(after! consult
  (add-to-list 'consult-buffer-sources 'my/consult-slack-source-hidden t))

(map! :leader :desc "Slack buffers" "o S" #'my/consult-slack-buffer)

;; Java Config
;; Mac-only
;;(setenv "JAVA_HOME"  "/Library/Java/JavaVirtualMachines/openjdk.jdk/Contents/Home/")
;;(setq lsp-java-java-path "/Library/Java/JavaVirtualMachines/openjdk.jdk/Contents/Home/bin/java")

;; Agent-shell
;;
(setq agent-shell-inhibit-system-sleep nil)
(setq agent-shell-busy-submit-default-function #'agent-shell-busy-submit-steer)
(setq agent-shell-busy-submit-override-function #'agent-shell-busy-submit-queue)

(use-package! colorful-mode
  :hook (prog-mode . colorful-mode)
  :custom
  (colorful-use-indicator t)
  (colorful-indicator-string "● "))

(use-package! comet-trail
  ;; :hook (prog-mode . comet-trail-mode)
  :custom
  (comet-trail-face nil)
  (comet-trail-speed 0.14)
  (comet-trail-minimum-distance 3))

(load! "typing-caret")

(defun grab-s3-bucket (url)
  (interactive "URL for Amazon s3 bucket: ")
  (shell-command (format "aws-vault exec prod-1 -- aws s3 cp %s -" url) (get-buffer-create url)))

(defun ls-to-buffer (url)
  (interactive "URL for Amazon s3 bucket: ")
  (shell-command (format "ls -la %s" url) (get-buffer-create url)))

;; (defun ls-curr ()
;;   (interactive)
;;   (with-temp-buffer
;;     (shell-command (format "ls -la /") (get-buffer-create))))
;; (use-package eglot
;;   :config
;;   (setq eglot-report-progress nil))
;; (use-package eglot-java :ensure t)
;;   (add-to-list
;;    'eglot-server-programs
;;    `((java-mode java-ts-mode) .
;;      ("jdtls"
;;       :initializationOptions
;;       (:bundles ["/home/torstein/.m2/repository/com/microsoft/java/com.microsoft.java.debug.plugin/0.51.1/com.microsoft.java.debug.plugin-0.51.1.jar"]))))

  ;; :hook
  ;; ((python-mode . eglot-ensure))

  ;; :bind
  ;; (("<f7>" . dape-step-in)
  ;;  ("<f8>" . dape-next)
  ;;  ("<f9>" . dape-continue)))

;;(use-package dape
;;  :after eglot
;;  :config
;;  (add-to-list
;;   'dape-configs
;;   `(java8705
;;     modes (java-mode java-ts-mode)
;;     hostname "localhost"
;;     port (lambda () (eglot-execute-command (eglot-current-server) "vscode.java.startDebugSession" nil))
;;     :request "attach"
;;     :hostname "localhost"
;;     :port 8705
;;     :type "java")))

;; (use-package eglot-java :after eglot)
;; ;;(use-package dap-mode :after lsp-mode :config (dap-auto-configure-mode))

(use-package! projectile)
(use-package! flycheck)
(use-package! yasnippet :config (yas-global-mode))
(use-package! lsp-mode :hook ((lsp-mode . lsp-enable-which-key-integration))
  :config (setq lsp-completion-enable-additional-text-edit nil))
(use-package! hydra)
(use-package! company)
;(use-package! lsp-ui)
(use-package! which-key :config (which-key-mode))
;; (use-package! lsp-java :config (add-hook 'java-mode-hook 'lsp))
(use-package! dap-mode :after lsp-mode :config (dap-auto-configure-mode))
(use-package! dap-java)
;;(use-package! helm-lsp)
;(use-package! helm)
(use-package! lsp-treemacs)
;;(use-package git-gutter)
;; (lsp-log-io t)

;; (use-package projectile
;;   :ensure t
;;   :init (projectile-mode +1)
;;   :config
;;   (define-key
;;    projectile-mode-map
;;    (kbd "C-c p")
;;    'projectile-command-map))
;; (add-to-list 'load-path "/your/path/to/dockerfile-mode/")

(add-hook 'compilation-filter-hook
          (lambda () (ansi-color-apply-on-region (point-min) (point-max))))

(use-package! lsp-mode
  :bind
  (:map lsp-mode-map
        (("\C-\M-b" . lsp-find-implementation)
         ("M-RET" . lsp-execute-code-action))))

(use-package! dap-java
  :after (lsp-java)
  :config
  (global-set-key (kbd "<f7>") 'dap-step-in)
  (global-set-key (kbd "<f8>") 'dap-next)
  (global-set-key (kbd "<f9>") 'dap-continue))

(defun my-java-mode-hook ()
  (auto-fill-mode)
  (flycheck-mode)
  (git-gutter-mode)
  (subword-mode)
  (yas-minor-mode)
  (set-fringe-style '(8 . 0))
  (unless (display-graphic-p)
    (set-face-background 'dap-ui-marker-face "color-166")
    (set-face-attribute 'dap-ui-marker-face nil :inherit nil)
    (set-face-background 'dap-ui-pending-breakpoint-face "blue")
    (set-face-attribute 'dap-ui-verified-breakpoint-face nil :inherit 'dap-ui-pending-breakpoint-face))

  (define-key c-mode-base-map (kbd "C-M-j") 'tkj-insert-serial-version-uuid)
  (define-key c-mode-base-map (kbd "C-m") 'c-context-line-break)
  (define-key c-mode-base-map (kbd "S-<f7>") 'gtags-find-tag-from-here)

  ;; Fix indentation for anonymous classes
  (c-set-offset 'substatement-open 0)
  (if (assoc 'inexpr-class c-offsets-alist)
      (c-set-offset 'inexpr-class 0))

  ;; Indent arguments on the next line as indented body.
  (c-set-offset 'arglist-intro '++))
;; (add-hook 'java-mode-hook 'my-java-mode-hook)

;; Eglot Java Config
;(add-to-list
;  'eglot-server-programs
;  `((java-mode java-ts-mode) .
;    ("jdtls"
;    :initializationOptions
;    (:bundles ["/home/alexl/.m2/repository/com/microsoft/java/com.microsoft.java.debug.plugin/0.53.1/com.microsoft.java.debug.plugin-0.53.1.jar"]))))
;(use-package! eglot-java :config (add-hook 'java-mode-hook 'eglot-java-mode))
;; jdtls returns jdt:// URIs for classes inside jars. They are written to read-only
;; temp files that stay attached to the jdtls they came from (`eglot-extend-to-xref').
;; Truename because eglot converts buffer truenames to URIs and /var is a symlink on macOS.
(defvar m/jdt-dir (file-truename (expand-file-name "jdt-sources/" temporary-file-directory)))
(defvar m/jdt-uris (make-hash-table :test #'equal))

(defun m/jdt-file-name-handler (operation &rest args)
  (let* ((uri (car args))
         (file (expand-file-name
                (format "%s/%s.java" (md5 uri)
                        (save-match-data
                          (if (string-match "\\([^/]+\\)\\.class\\?" uri) (match-string 1 uri) "Class")))
                m/jdt-dir)))
    (unless (gethash file m/jdt-uris)
      (let ((source (jsonrpc-request (eglot-current-server) :java/classFileContents (list :uri uri))))
        (make-directory (file-name-directory file) t)
        (when (file-exists-p file) (delete-file file))
        (with-temp-file file (insert source))
        (set-file-modes file #o444))
      (puthash file uri m/jdt-uris))
    (apply operation file (cdr args))))

(defun m/java-eglot-h ()
  (setq-local eglot-extend-to-xref t)
  (if (string-prefix-p m/jdt-dir (or buffer-file-name ""))
      (add-hook 'kill-buffer-hook (lambda () (remhash buffer-file-name m/jdt-uris)) nil t)
    (eglot-ensure)))

(use-package! eglot
  :init
  (add-hook 'java-mode-hook #'m/java-eglot-h)
  :config
  ;; jdtls asks to watch the project's parent dir, and eglot would kqueue every directory under it.
  (setq eglot-watch-files-outside-project-root nil)
  (add-to-list 'file-name-handler-alist '("\\`jdt://" . m/jdt-file-name-handler))
  (advice-add 'eglot-path-to-uri :around
              (lambda (fn path &rest args) (or (gethash path m/jdt-uris) (apply fn path args))))
  (add-to-list 'eglot-server-programs
               `((java-mode java-ts-mode)
                 "jdtls" ,(concat "--jvm-arg=-javaagent:" (expand-file-name "~/.m2/repository/org/projectlombok/lombok/1.18.44/lombok-1.18.44.jar"))
                 :initializationOptions (:extendedClientCapabilities (:classFileContentsSupport t)))))

(require 'slack-org-link)
;; Setup splashscreen
(setq fancy-splash-image (expand-file-name "doom-void.svg" doom-user-dir))

(when (modulep! :editor evil)
  (load! "vim-overrides.el"))
(load! "glab-pipeline.el")
;; (setq-hook! 'js-mode-hook +format-with-lsp 'prettier-js-mode)
;; (setq-hook! 'js-mode-hook +format-with :none)
;; (add-hook 'js-mode-hook 'prettier-js-mode)
;(map! :after evil
;      :map evil-motion-state-map
;      "j" #'evil-backward-char
;      "k" #'evil-next-line
;      "l" #'evil-previous-line
;      ";" #'evil-next-char
;      "'" #'evil-repeat-find-char)
;(map! :after evil 
;      :map evil-normal-state-map
;      ";" #'evil-forward-char)
(after! lsp-ui
  (setq lsp-ui-sideline-diagnostic-max-lines 10))
;; Let mise resolve project tools or the global defaults, including Prettier.
(let ((shims (expand-file-name "~/.local/share/mise/shims")))
  (when (file-directory-p shims)
    (add-to-list 'exec-path shims)
    (unless (member shims (split-string (getenv "PATH") path-separator))
      (setenv "PATH" (concat shims path-separator (getenv "PATH"))))))
(setq exec-path (append exec-path '("/Users/alexander.gunning@mambu.com/go/bin")))

;; LSP Configs
(setq lsp-semantic-tokens-enable t)
(setq lsp-semantic-tokens-honor-refresh-requests t)
(setq lsp-enable-links t)

;; (use-package eldoc-box)

;; accept completion from copilot and fallback to company
;; (use-package! copilot
;;   :hook (prog-mode . copilot-mode)
;;   :bind (:map copilot-completion-map
;;               ("<tab>" . 'copilot-accept-completion)
;;               ("TAB" . 'copilot-accept-completion)
;;               ("C-TAB" . 'copilot-accept-completion-by-word)
;;               ("C-<tab>" . 'copilot-accept-completion-by-word)
;;               ("C-M-]" . 'copilot-next-completion)))
;; TypeScript and TSX
(defun m/typescript-eglot-contact (&optional _interactive)
  ;; Prefer workspace TypeScript. mise installs its fallback separately from the server.
  (let* ((dir (and (executable-find "mise")
                   (car (ignore-errors (process-lines "mise" "where" "npm:typescript")))))
         (fallback (and dir (expand-file-name "node_modules/typescript/lib/tsserver.js" dir))))
    (append '("typescript-language-server" "--stdio")
            (when (and fallback (file-readable-p fallback))
              `(:initializationOptions (:tsserver (:fallbackPath ,fallback)))))))

(after! eglot
  (add-to-list 'eglot-server-programs
               '(((typescript-mode :language-id "typescript")
                  (typescript-ts-mode :language-id "typescript")
                  (tsx-ts-mode :language-id "typescriptreact"))
                 . m/typescript-eglot-contact)))

(dolist (hook '(typescript-mode-hook typescript-ts-mode-hook tsx-ts-mode-hook))
  (add-hook hook #'eglot-ensure))

;; (use package envrc
;;      :ensure t
;;      :init
;;      '(envrc-global-mode))
;; (load! "./additionalpkgs/flycheck-overlay.el")
;; (after! flycheck
;;   (require 'flycheck-overlay))

;; Python Language Configs
(setq python-shell-interpreter "/Users/alexander.gunning@mambu.com/.local/bin/python")
;; TY (LSP) - Python language server
(setq m/python-ty
      '("uvx" "ty" "server"))

(require 'dape)
(add-to-list 'dape-configs
     '(debugpy
       modes (python-mode python-ts-mode jinja2-mode)
       command "python"
       command-args ["-m" "debugpy.adapter" "--host" "0.0.0.0" "--port" :autoport]
       port :autoport
       :type "python"
       :request "launch"
       :program dape-buffer-default
       ;; :program "src/mambu_data_insights_ai_shared/run_etl_log_dive_agent.py"
       ;; :module "flask"
       ;; :args ["--app" "src" "run" "--no-debugger" "--no-reload"]
       :console "integratedTerminal"
       :showReturnValue t
       :justMyCode nil
       :envFile "./.env"
       ;; :env ["PYTHONPATH=${workspaceFolder}/mambu-data-insights-ai-shared/src:${workspaceFolder}/mambu-composable-agentic-framework/src:${workspaceFolder}/mambu-data-insights-ai/src"]
       :jinja t
       :cwd dape-cwd-fn))

(use-package! eglot
  :init
  (add-hook 'python-mode-hook 'eglot-ensure)
  :config
  (add-to-list 'eglot-server-programs `((python-ts-mode python-mode) . , m/python-ty)))

;; Jinja2 templates
(use-package! jinja2-mode)
(add-to-list 'auto-mode-alist '("\\.j2\\'" . jinja2-mode))

;; Ghostel (libghostty terminal)
(use-package! ghostel
  :init (setq ghostel-shell (or (executable-find "fish") shell-file-name))
  :bind (:map ghostel-semi-char-mode-map
         ("C-s"  . consult-line)
         ("C-k"  . my/ghostel-send-C-k-and-kill)
         ;; Go up/down the shell history with M-p/M-n like eshell
         ("M-p" . (lambda () (interactive) (ghostel-send-key "p" "ctrl")))
         ("M-n" . (lambda () (interactive) (ghostel-send-key "n" "ctrl"))))
  :config
  (defun my/ghostel-send-C-k-and-kill ()
    "Send `C-k' to ghostel.
Like normal Emacs `C-k'.  Kill to end of line and put content in kill-ring."
    (interactive)
    (kill-ring-save (point) (line-end-position))
    (ghostel-send-key "k" "ctrl"))
  (add-to-list 'ghostel-eval-cmds '("magit-status-setup-buffer" magit-status-setup-buffer)))

(after! project
  (add-to-list 'project-switch-commands '(ghostel-project "Ghostel") t)
  (add-to-list 'project-switch-commands '(consult-ghostel-project "Ghostel buffers") t))

(use-package! evil-ghostel
  :after (ghostel evil)
  :hook (ghostel-mode . evil-ghostel-mode)
  :config
  (defun my/ghostel-open-link-or-return ()
    "Open the Ghostel link at point, otherwise do what RET normally does."
    (interactive)
    (if (ghostel--uri-at-pos (point))
        (ghostel-open-link-at-point)
      (let ((cmd (lookup-key (current-local-map) (this-command-keys-vector))))
        (when (commandp cmd)
          (call-interactively cmd)))))
  (map! :map evil-ghostel-mode-map
        :n "RET"      #'my/ghostel-open-link-or-return
        :n "<return>" #'my/ghostel-open-link-or-return))

(use-package! consult-ghostel
  :after (consult ghostel)
  :config (consult-ghostel-mode))

(map! :leader
      :desc "Ghostel terminals"          "M" #'consult-ghostel
      (:prefix "p"
       :desc "Ghostel in project"        "m" #'ghostel-project
       :desc "Project ghostel terminals" "M" #'consult-ghostel-project))

;; Terragrunt 
;; (use-package eglot
;;   :init
;;   (add-hook 'hcl-mode-hook 'eglot-ensure)
;;   :config
;;   (add-to-list 'eglot-server-programs `((hcl-ts-mode hcl-mode) . , ("ll"))))

(after! editorconfig
  (add-to-list 'editorconfig-indentation-alist
               '(qml-ts-mode qml-ts-mode-indent-offset)))

(set-formatter! 'qmlformat
  '("/usr/lib/qt6/bin/qmlformat" "--indent-width"
    (number-to-string qml-ts-mode-indent-offset) input)
  :modes '(qml-ts-mode))

;; Prefer qmlformat over LSP for manual formatting.
(setq-hook! 'qml-ts-mode-hook +format-with 'qmlformat)

(load! "qml-imports")

(use-package! qml-ts-mode
  :mode "\\.qml\\'"
  :init
  ;; Void installs Qt tools outside PATH.
  (after! eglot
    (add-to-list 'eglot-server-programs
                 `((qml-ts-mode :language-id "qml")
                   ,(or (executable-find "qmlls") "/usr/lib/qt6/bin/qmlls"))))
  (defun my/qml-setup ()
    ;; Use the buffer's EditorConfig offset for nested QML objects.
    (treesit-simple-indent-add-rules
     'qmljs
     '(((node-is "}") parent-bol 0)
       ((parent-is "ui_object_initializer")
        parent-bol qml-ts-mode-indent-offset)))
    (setq-local electric-indent-chars '(?\n ?\( ?\) ?{ ?} ?\[ ?\] ?\; ?,))
    (when (and buffer-file-name (not (file-remote-p buffer-file-name))
               (or (executable-find "qmlls") (file-executable-p "/usr/lib/qt6/bin/qmlls")))
      (eglot-ensure)))
  (add-hook 'qml-ts-mode-hook #'my/qml-setup))

(setq treesit-language-source-alist
   '((bash "https://github.com/tree-sitter/tree-sitter-bash")
     (cmake "https://github.com/uyha/tree-sitter-cmake")
     (css "https://github.com/tree-sitter/tree-sitter-css")
     (elisp "https://github.com/Wilfred/tree-sitter-elisp")
     (go "https://github.com/tree-sitter/tree-sitter-go")
     (html "https://github.com/tree-sitter/tree-sitter-html")
     (java "https://github.com/tree-sitter/tree-sitter-java")
     (javascript "https://github.com/tree-sitter/tree-sitter-javascript" "master" "src")
     (json "https://github.com/tree-sitter/tree-sitter-json")
     (make "https://github.com/alemuller/tree-sitter-make")
     (markdown "https://github.com/ikatyang/tree-sitter-markdown")
     (python "https://github.com/tree-sitter/tree-sitter-python")
     (qmljs "https://github.com/yuja/tree-sitter-qmljs")
     (hcl "https://github.com/tree-sitter-grammars/tree-sitter-hcl")
     (toml "https://github.com/tree-sitter/tree-sitter-toml")
     (tsx "https://github.com/tree-sitter/tree-sitter-typescript" "master" "tsx/src")
     (typescript "https://github.com/tree-sitter/tree-sitter-typescript" "master" "typescript/src")
     (yaml "https://github.com/ikatyang/tree-sitter-yaml")))
;; Loading tree-sitter package
;(require 'tree-sitter-langs)
;(require 'tree-sitter)

;; Activate tree-sitter globally (minor mode registered on every buffer)
;(global-tree-sitter-mode)
;(add-hook 'tree-sitter-after-on-hook #'tree-sitter-hl-mode)


;; Some functionality uses this to identify you, e.g. GPG configuration, email
;; clients, file templates and snippets. It is optional.
(setq user-full-name "John Doe"
      user-mail-address "john@doe.com")

;; Doom exposes five (optional) variables for controlling fonts in Doom:
;;
;; - `doom-font' -- the primary font to use
;; - `doom-variable-pitch-font' -- a non-monospace font (where applicable)
;; - `doom-big-font' -- used for `doom-big-font-mode'; use this for
;;   presentations or streaming.
;; - `doom-unicode-font' -- for unicode glyphs
;; - `doom-serif-font' -- for the `fixed-pitch-serif' face
;;
;; See 'C-h v doom-font' for documentation and more examples of what they
;; accept. For example:
;;
;;(setq doom-font (font-spec :family "Fira Code" :size 12 :weight 'semi-light)
;;      doom-variable-pitch-font (font-spec :family "Fira Sans" :size 13))
;;
;; If you or Emacs can't find your font, use 'M-x describe-font' to look them
;; up, `M-x eval-region' to execute elisp code, and 'M-x doom/reload-font' to
;; refresh your font settings. If Emacs still can't find your font, it likely
;; wasn't installed correctly. Font issues are rarely Doom issues!
(setq doom-font (font-spec :family "JetBrains Mono" :size 20 :weight 'regular))


;; There are two ways to load a theme. Both assume the theme is installed and
;; available. You can either set `doom-theme' or manually load a theme with the
;; `load-theme' function. This is the default:
;; (setq doom-theme 'doom-one)
;; (setq doom-theme 'doom-acario-dark)
(if IS-LINUX
    (progn
      ;; Xenodium's theme + moody/minions modeline on Void Linux
      (setq doom-theme 'materialized)
      (use-package! moody
        :config
        (setq x-underline-at-descent-line t)
        (setq-default mode-line-format
                      '(" "
                        mode-line-front-space
                        mode-line-client
                        mode-line-frame-identification
                        mode-line-buffer-identification
                        " "
                        mode-line-position
                        (vc-mode vc-mode)
                        " " mode-line-modes
                        mode-line-misc-info
                        mode-line-end-spaces))
        (moody-replace-mode-line-buffer-identification)
        (moody-replace-vc-mode))
      (use-package! minions
        :custom
        (minions-mode-line-lighter "…")
        (minions-mode-line-delimiters '("" . ""))
        :config
        (minions-mode +1)))
  (after! doom-themes
    (load-theme 'doom-nano-dark t)))
;; (setq doom-theme 'au-salina-night)
;; (use-package! au-themes
;;   :config
;;   ;; Live preview: M-x au-themes-select / au-themes-toggle
;;   )

;; This determines the style of line numbers in effect. If set to `nil', line
;; numbers are disabled. For relative line numbers, set this to `relative'.
(setq display-line-numbers-type t)

;; If you use `org' and don't want your org files in the default location below,
;; change `org-directory'. It must be set before org loads!
(setq org-directory "~/org/")


;; Whenever you reconfigure a package, make sure to wrap your config in an
;; `after!' block, otherwise Doom's defaults may override your settings. E.g.
;;
;;   (after! PACKAGE
;;     (setq x y))
;;
;; The exceptions to this rule:
;;
;;   - Setting file/directory variables (like `org-directory')
;;   - Setting variables which explicitly tell you to set them before their
;;     package is loaded (see 'C-h v VARIABLE' to look up their documentation).
;;   - Setting doom variables (which start with 'doom-' or '+').
;;
;; Here are some additional functions/macros that will help you configure Doom.
;;
;; - `load!' for loading external *.el files relative to this one
;; - `use-package!' for configuring packages
;; - `after!' for running code after a package has loaded
;; - `add-load-path!' for adding directories to the `load-path', relative to
;;   this file. Emacs searches the `load-path' when you load packages with
;;   `require' or `use-package'.
;; - `map!' for binding new keys
;;
;; To get information about any of these functions/macros, move the cursor over
;; the highlighted symbol at press 'K' (non-evil users must press 'C-c c k').
;; This will open documentation for it, including demos of how they are used.
;; Alternatively, use `C-h o' to look up a symbol (functions, variables, faces,
;; etc).
;;
;; You can also try 'gd' (or 'C-c c d') to jump to their definition and see how
;; they are implemented.
