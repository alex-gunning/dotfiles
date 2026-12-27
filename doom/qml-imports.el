;;; qml-imports.el -*- lexical-binding: t; -*-

;; qmlls can report an unresolved type without offering an import edit.
(defvar my/qml-module-index nil)

(defun my/qml-index-modules ()
  "Index Qt's installed type metadata and QML components."
  (interactive)
  (let ((index (make-hash-table :test #'equal)))
    (dolist (file (directory-files-recursively "/usr/lib/qt6/qml" "\\(?:\\.qmltypes\\|qmldir\\)\\'"))
      (with-temp-buffer
        (insert-file-contents file)
        (if (string-suffix-p ".qmltypes" file)
            (while (re-search-forward "\"\\([[:alnum:]_.]+\\)/\\([A-Z][[:alnum:]_]*\\) [0-9]" nil t)
              (cl-pushnew (match-string 1) (gethash (match-string 2) index) :test #'equal))
          (when (re-search-forward "^module[ \t]+\\([^ \t\n]+\\)" nil t)
            (let ((module (match-string 1)))
              (while (re-search-forward "^[ \t]*\\(?:singleton[ \t]+\\)?\\([A-Z][[:alnum:]_]*\\)[ \t]+.*\\.qml\\_>" nil t)
                (cl-pushnew module (gethash (match-string 1) index) :test #'equal)))))))
    (setq my/qml-module-index index)))

(defun my/qml-missing-imports ()
  "Find installed modules for the unresolved type at point."
  (let ((type (thing-at-point 'symbol t)))
    (when (and type (bound-and-true-p flymake-mode)
               (seq-some (lambda (d) (string-match-p "\\[import\\]" (flymake-diagnostic-text d)))
                         (flymake-diagnostics (point))))
      (seq-remove
       (lambda (module)
         (save-excursion
           (goto-char (point-min))
           (re-search-forward (concat "^[ \t]*import[ \t]+" (regexp-quote module)
                                      "\\(?:[ \t]+[0-9.]+\\)?[ \t]*;?[ \t]*\\(?://.*\\)?$") nil t)))
       (gethash type (or my/qml-module-index (my/qml-index-modules)))))))

(defun my/qml-insert-import (module)
  "Insert MODULE after the import block, preserving pragmas and comments."
  (save-excursion
    (goto-char (point-min))
    (while (progn (forward-comment (point-max))
                  (looking-at "\\(?:pragma\\|import\\)\\_>"))
      (forward-line 1))
    (beginning-of-line)
    (skip-chars-backward " \t\n")
    (unless (bobp) (insert "\n"))
    (insert "import " module)
    (unless (looking-at "\n") (insert "\n\n"))))

(defun my/qml-code-actions ()
  "Offer missing imports alongside the server's code actions."
  (interactive)
  (let ((modules (unless (or current-prefix-arg (use-region-p)) (my/qml-missing-imports))))
    (if (null modules)
        (call-interactively #'eglot-code-actions)
      (let* ((choices (append
                       (mapcar (lambda (m) (cons (concat "import " m) m)) modules)
                       (mapcar (lambda (a) (cons (plist-get a :title) a))
                               (eglot-code-actions (point)))))
             (choice (cdr (assoc (completing-read "QML action: " choices nil t)
                                 choices))))
        (cond ((stringp choice) (my/qml-insert-import choice))
              (choice (eglot-execute (eglot-current-server) choice)))))))

(after! qml-ts-mode
  (define-key qml-ts-mode-map [remap eglot-code-actions] #'my/qml-code-actions))
