;;; typing-caret.el -*- lexical-binding: t; -*-

;; Keep point and text insertion synchronous. A narrow child frame draws the
;; caret between character cells until the native bar takes over again.
(defvar my/caret-duration 0.075)
(defvar my/caret-frame nil)
(defvar my/caret-timer nil)
(defvar my/caret-window nil)
(defvar-local my/caret-start nil)
(defvar-local my/caret-original-type nil)

(defun my/caret-stop ()
  (when my/caret-timer
    (cancel-timer my/caret-timer)
    (setq my/caret-timer nil)
    (when (window-live-p my/caret-window)
      (internal-show-cursor my/caret-window t))
    (when (frame-live-p my/caret-frame)
      (make-frame-invisible my/caret-frame t))))

(defun my/caret-prepare (height)
  (let ((frame-resize-pixelwise t)
        (color (frame-parameter nil 'cursor-color)))
    (unless (and (frame-live-p my/caret-frame)
                 (eq (frame-parent my/caret-frame) (selected-frame)))
      (when (frame-live-p my/caret-frame) (delete-frame my/caret-frame))
      (setq my/caret-frame
            (make-frame
             `((parent-frame . ,(selected-frame)) (visibility . nil)
               (no-accept-focus . t) (no-focus-on-map . t) (no-other-frame . t)
               (desktop-dont-save . t) (undecorated . t) (minibuffer . nil)
               (internal-border-width . 0) (child-frame-border-width . 0)
               (left-fringe . 0) (right-fringe . 0) (vertical-scroll-bars . nil)
               (no-special-glyphs . t) (background-color . ,color)
               ;; A frame has a minimum width of one character.
               (font . "Monospace:pixelsize=2") (min-width . 0) (min-height . 0)
               (width . (text-pixels . 2)) (height . (text-pixels . ,height)))))
      (with-current-buffer (get-buffer-create " *typing caret*")
        (setq-local mode-line-format nil header-line-format nil cursor-type nil)
        (set-window-buffer (frame-root-window my/caret-frame) (current-buffer))))
    (unless (equal color (frame-parameter my/caret-frame 'background-color))
      (set-frame-parameter my/caret-frame 'background-color color))
    (unless (= height (frame-pixel-height my/caret-frame))
      (set-frame-size my/caret-frame 2 height t))))

(defun my/caret-before ()
  (my/caret-stop)
  (setq my/caret-start
        (when (and (eq this-command 'self-insert-command)
                   (display-graphic-p) (not executing-kbd-macro)
                   (not (bound-and-true-p comet-trail-mode)))
          (posn-x-y (posn-at-point)))))

(defun my/caret-after ()
  (when-let* ((start (prog1 my/caret-start (setq my/caret-start nil)))
              (end (posn-x-y (posn-at-point)))
              (dx (- (car end) (car start)))
              (_ (and (= (cdr start) (cdr end)) (< 0 dx)
                      (<= dx (* 2 (frame-char-width))))))
    (let* ((edges (window-inside-pixel-edges))
           (x (+ (car edges) (car start)))
           (y (+ (cadr edges) (cdr start)))
           (buffer (current-buffer)))
      (my/caret-prepare (line-pixel-height))
      (setq my/caret-window (selected-window))
      (set-frame-position my/caret-frame x y)
      (make-frame-visible my/caret-frame)
      (internal-show-cursor my/caret-window nil)
      (let ((began (float-time)))
        (setq my/caret-timer
              (run-at-time
               0.012 0.012
               (lambda ()
                 (let ((u (/ (- (float-time) began) my/caret-duration)))
                   (if (or (>= u 1) (not (frame-live-p my/caret-frame))
                           (not (eq my/caret-window (selected-window)))
                           (not (eq buffer (window-buffer my/caret-window))))
                       (my/caret-stop)
                     (set-frame-position my/caret-frame
                                         (+ x (round (* dx u (- 2 u)))) y))))))))))

(define-minor-mode my/typing-caret-mode
  "Ease the graphical text caret forward on ordinary typing."
  :lighter nil
  (if my/typing-caret-mode
      (progn
        (unless (memq #'my/caret-before pre-command-hook)
          (setq my/caret-original-type cursor-type))
        ;; Evil manages its own bar in insert state and box in normal state.
        (unless (bound-and-true-p evil-local-mode)
          (setq-local cursor-type '(bar . 2)))
        (add-hook 'pre-command-hook #'my/caret-before nil t)
        (add-hook 'post-command-hook #'my/caret-after nil t))
    (my/caret-stop)
    (unless (bound-and-true-p evil-local-mode)
      (setq-local cursor-type my/caret-original-type))
    (remove-hook 'pre-command-hook #'my/caret-before t)
    (remove-hook 'post-command-hook #'my/caret-after t)))

;; (add-hook 'prog-mode-hook #'my/typing-caret-mode)
