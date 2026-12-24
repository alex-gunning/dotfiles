;;; glab-pipeline.el -*- lexical-binding: t; -*-
;; GitLab CI pipelines and job logs in Emacs buffers, using the `glab' CLI's login.
;;   SPC g i    my/glab-pipeline       pipeline for the current branch, or a pipeline URL, ID or branch
;;   SPC g I    my/glab-pipeline-live  a branch's pipeline streamed by `glab ci status --live'
;;   SPC g l P  my/glab-pipelines      recent pipelines in the current repo
;; In those buffers: RET opens the pipeline or job log, o opens it in the browser,
;; gr refreshes, q quits. Job logs are compilation buffers, so gr re-fetches them too.

(require 'ansi-color)
(require 'compile)

(defvar ghostel-kill-buffer-on-exit)
(declare-function ghostel-exec "ghostel")

(defvar-local my/glab--args nil
  "glab arguments that fetch this buffer's JSON.")
(defvar-local my/glab--render nil
  "Function that draws this buffer from glab's parsed JSON.")
(defvar-local my/glab--repo nil
  "Repo passed to glab with -R, or nil to use the repo of `default-directory'.")
(defvar-local my/glab--url nil
  "Web URL of this buffer's pipeline.")

(defvar-keymap my/glab-mode-map
  :parent special-mode-map
  "RET" #'my/glab-visit
  "o"   #'my/glab-browse)

(define-derived-mode my/glab-mode special-mode "glab"
  "Major mode for GitLab pipeline buffers."
  (setq-local revert-buffer-function #'my/glab--revert))

(map! :after evil
      :map my/glab-mode-map
      :nm "RET"      #'my/glab-visit
      :nm "<return>" #'my/glab-visit
      :nm "o"        #'my/glab-browse
      :nm "gr"       #'revert-buffer
      :nm "q"        #'quit-window)

(defun my/glab--revert (&rest _)
  "Re-fetch this buffer's JSON with glab and redraw it."
  (let* ((buf (current-buffer))
         (args my/glab--args)
         (out (generate-new-buffer " *glab-out*"))
         (err (make-pipe-process :name "glab-stderr" :noquery t :sentinel #'ignore
                                 :buffer (generate-new-buffer " *glab-err*"))))
    (setq mode-line-process ":fetching")
    (make-process
     :name "glab" :buffer out :stderr err :noquery t
     ;; On a pty glab thinks it has a terminal and writes colour queries into its output.
     :connection-type 'pipe
     :command (cons "glab" args)
     :sentinel
     (lambda (proc _event)
       (unless (process-live-p proc)
         (unwind-protect
             (when (buffer-live-p buf)
               (with-current-buffer buf
                 (let ((inhibit-read-only t)
                       (line (line-number-at-pos)))
                   (erase-buffer)
                   (condition-case e
                       (if (zerop (process-exit-status proc))
                           (funcall my/glab--render
                                    (with-current-buffer out
                                      (goto-char (point-min))
                                      (json-parse-buffer :object-type 'alist :array-type 'list
                                                         :null-object nil :false-object nil)))
                         (error "exited with status %d" (process-exit-status proc)))
                     (error
                      (erase-buffer)
                      (insert (propertize (format "glab %s: %s\n\n" (string-join args " ")
                                                  (error-message-string e))
                                          'face 'error)
                              (with-current-buffer out (buffer-string))
                              (with-current-buffer (process-buffer err) (buffer-string)))))
                   (goto-char (point-min))
                   (forward-line (1- line)))
                 (setq mode-line-process nil)))
           (kill-buffer out)
           (kill-buffer (process-buffer err))))))))

(defun my/glab--show (name args render &optional repo)
  "Pop to buffer NAME, drawn by RENDER from the JSON printed by `glab ARGS'."
  (let ((dir default-directory))
    (with-current-buffer (get-buffer-create name)
      (my/glab-mode)
      (setq default-directory dir
            my/glab--args (append args (and repo (list "-R" repo)))
            my/glab--render render
            my/glab--repo repo)
      (revert-buffer)
      (pop-to-buffer (current-buffer)))))

(defun my/glab--repo-name ()
  (file-name-nondirectory
   (directory-file-name (or (locate-dominating-file default-directory ".git")
                            default-directory))))

(defun my/glab--status (status &optional allow-failure)
  "STATUS padded to a column and coloured like GitLab's badges."
  (propertize (format "%-9s" status)
              'face (pcase status
                      ("success" 'success)
                      ("failed" (if allow-failure 'warning 'error))
                      ((or "running" "pending" "created" "preparing" "waiting_for_resource") 'warning)
                      (_ 'shadow))))

(defun my/glab--duration (seconds)
  (if (numberp seconds)
      (let ((s (round seconds)))
        (if (< s 60) (format "%ds" s) (format "%dm%02ds" (/ s 60) (% s 60))))
    ""))

(defun my/glab--time (iso)
  (if iso (format-time-string "%F %R" (date-to-time iso)) ""))

(defun my/glab--insert-item (prop item &rest strings)
  "Insert STRINGS as one line carrying ITEM in text property PROP."
  (insert (propertize (apply #'concat strings) prop item) "\n"))

(defun my/glab--render-pipeline (pipeline)
  (let-alist pipeline
    (setq my/glab--url .web_url)
    (insert (propertize (format "Pipeline #%s" .id) 'face 'bold) "  "
            (string-trim-right (my/glab--status .status)) "  " .ref " @ " (substring .sha 0 8) "\n"
            (format "%s · %s · created %s · took %s\n"
                    .user.username .source (my/glab--time .created_at) (my/glab--duration .duration))
            .web_url "\n")
    (let (stages)
      (dolist (job (seq-sort-by (lambda (job) (alist-get 'id job)) #'< .jobs))
        (let ((stage (alist-get 'stage job)))
          (unless (assoc stage stages)
            (push (list stage) stages))
          (push job (cdr (assoc stage stages)))))
      (pcase-dolist (`(,stage . ,jobs) (nreverse stages))
        (insert "\n" (propertize stage 'face 'font-lock-keyword-face) "\n")
        (dolist (job (nreverse jobs))
          (let-alist job
            (my/glab--insert-item
             'my/glab-job job
             "  " (my/glab--status .status .allow_failure)
             (format "%7s  " (my/glab--duration .duration))
             .name
             (if (member .failure_reason '(nil ""))
                 ""
               (propertize (format "  (%s)" .failure_reason) 'face 'shadow)))))))))

(defun my/glab--render-pipelines (pipelines)
  (insert (propertize (format "Recent pipelines in %s" (my/glab--repo-name)) 'face 'bold) "\n\n")
  (dolist (pipeline pipelines)
    (let-alist pipeline
      (my/glab--insert-item
       'my/glab-pipeline pipeline
       "  " (my/glab--status .status)
       (format "#%-11s %s  %s" .id (my/glab--time .created_at) .ref)))))

(defun my/glab-pipeline (target)
  "Show a GitLab CI pipeline and its jobs, grouped by stage.
TARGET is a pipeline URL, a pipeline ID, a branch, or empty for the
current branch."
  (interactive (list (string-trim (read-string "Pipeline URL, ID or branch (empty for current branch): "))))
  (let (name args repo)
    (cond
     ((string-match "\\`https?://[^/]+/\\(.+?\\)/-/pipelines/\\([0-9]+\\)" target)
      (setq repo (match-string 1 target)
            name (match-string 2 target)
            args (list "-p" name)))
     ((string-match-p "\\`[0-9]+\\'" target)
      (setq name target
            args (list "-p" target)))
     (t
      (let ((branch (if (string-empty-p target)
                        (or (ignore-errors (car (process-lines "git" "branch" "--show-current")))
                            (user-error "Not on a git branch"))
                      target)))
        (setq name (format "%s: %s" (my/glab--repo-name) branch)
              args (list "-b" branch)))))
    (my/glab--show (format "*glab pipeline %s*" name)
                   (append '("ci" "get" "-F" "json") args)
                   #'my/glab--render-pipeline
                   repo)))

(defun my/glab-pipelines ()
  "List recent GitLab CI pipelines for the current repo."
  (interactive)
  (my/glab--show (format "*glab pipelines: %s*" (my/glab--repo-name))
                 '("ci" "list" "-F" "json" "-P" "30")
                 #'my/glab--render-pipelines))

(define-derived-mode my/glab-log-mode compilation-mode "glab-log"
  "Major mode for GitLab CI job logs."
  (setq-local compilation-error-regexp-alist nil)
  ;; Runs before ansi-color, which would otherwise eat the \e[0K that ends each section marker.
  (add-hook 'compilation-filter-hook #'my/glab--clean-log -90 t)
  (add-hook 'compilation-filter-hook #'ansi-color-compilation-filter nil t))

(defun my/glab--clean-log ()
  "Strip GitLab's section markers and erase-line codes from new log output."
  (let ((inhibit-read-only t))
    (save-excursion
      (goto-char compilation-filter-start)
      (forward-line 0)
      (while (re-search-forward "section_\\(?:start\\|end\\):[0-9]+:[^\e\n]*\e\\[0?K\\|\e\\[0?K" nil t)
        (replace-match "")))))

(defun my/glab-job-log (job)
  "Show JOB's log, streaming it while the job is still running."
  (let ((id (number-to-string (alist-get 'id job))))
    (compilation-start (mapconcat #'shell-quote-argument
                                  `("glab" "ci" "trace" ,id ,@(and my/glab--repo (list "-R" my/glab--repo)))
                                  " ")
                       #'my/glab-log-mode
                       (lambda (_) (format "*glab job %s*" id)))))

(defun my/glab-pipeline-live (branch)
  "Follow BRANCH's pipeline with `glab ci status --live' in a ghostel terminal.
When the pipeline ends glab offers to show job logs or retry; the buffer
is kept after glab exits."
  (interactive
   (let ((current (ignore-errors (car (process-lines "git" "branch" "--show-current")))))
     (list (read-string (format-prompt "Branch" current) nil nil current))))
  (require 'ghostel)
  (let ((dir default-directory)
        (buf (get-buffer-create (format "*glab live %s: %s*" (my/glab--repo-name) branch))))
    (pop-to-buffer buf)
    (unless (process-live-p (get-buffer-process buf))
      (setq default-directory dir)
      ;; glab can exit before the buffer-local below is set, and `ghostel-exec' resets locals.
      (let ((ghostel-kill-buffer-on-exit nil))
        (ghostel-exec buf "glab" (list "ci" "status" "--live" "-b" branch)))
      (setq-local ghostel-kill-buffer-on-exit nil))))

(defun my/glab-visit ()
  "Open the job log or pipeline on this line."
  (interactive)
  (if-let* ((job (get-text-property (point) 'my/glab-job)))
      (my/glab-job-log job)
    (if-let* ((pipeline (get-text-property (point) 'my/glab-pipeline)))
        (my/glab-pipeline (number-to-string (alist-get 'id pipeline)))
      (user-error "No job or pipeline on this line"))))

(defun my/glab-browse ()
  "Browse the job or pipeline on this line, else this buffer's pipeline."
  (interactive)
  (browse-url (or (alist-get 'web_url (or (get-text-property (point) 'my/glab-job)
                                          (get-text-property (point) 'my/glab-pipeline)))
                  my/glab--url
                  (user-error "Nothing to open here"))))

(map! :leader
      (:prefix "g"
       :desc "CI pipeline" "i" #'my/glab-pipeline
       :desc "CI pipeline (live)" "I" #'my/glab-pipeline-live
       (:prefix "l"
        :desc "List CI pipelines" "P" #'my/glab-pipelines)))
