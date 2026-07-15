;;; thesis-workspace-layout.el --- Three-pane workspace -*- lexical-binding: t; -*-

(require 'cl-lib)
(require 'recentf)
(require 'thesis-dashboard)
(require 'thesis-workspace-agenda)
(require 'thesis-workspace-deft)

(defcustom thesis-workspace-right-width
  0.60
  "Fraction of the frame allocated to the right-hand side."
  :type 'float)

(defcustom thesis-workspace-right-width 0.60
  "Fraction of frame width assigned to the right column."
  :type 'number)

(defcustom thesis-workspace-agenda-height 0.54
  "Fraction of right column height assigned to Agenda."
  :type 'number)

(defcustom thesis-workspace-recent-limit 6
  "Number of recent research files shown."
  :type 'integer)

(defvar thesis-workspace--saved-window-config nil)
(defvar thesis-workspace--left-window nil)
(defvar thesis-workspace--agenda-window nil)
(defvar thesis-workspace--deft-window nil)
(defvar thesis-workspace--writing-only nil)

(defun thesis-workspace--pane-header (title subtitle)
  (setq-local
   header-line-format
   `(:eval
     (let ((left ,(concat "  " title))
           (right ,subtitle))
       (concat
        (propertize left 'face '(:weight semi-bold))
        (propertize " "
                    'display
                    `(space :align-to
                            (- right ,(+ 2 (string-width right)))))
        (propertize right 'face '(:height 0.9 :slant italic)))))))

(defun thesis-workspace--recent-files ()
  (recentf-mode 1)
  (cl-subseq
   (cl-remove-if-not
    (lambda (file)
      (and (file-readable-p file)
           (string-match-p "\\.\\(tex\\|org\\|R\\|Rmd\\|py\\|md\\)\\'" file)))
    recentf-list)
   0
   (min thesis-workspace-recent-limit
        (length
         (cl-remove-if-not
          (lambda (file)
            (and (file-readable-p file)
                 (string-match-p "\\.\\(tex\\|org\\|R\\|Rmd\\|py\\|md\\)\\'" file)))
          recentf-list)))))

(defun thesis-workspace--insert-recent ()
  (thesis-dashboard--insert-section "🕒" "Recently Edited")
  (let ((files (thesis-workspace--recent-files)))
    (if files
        (dolist (file files)
          (insert "  ")
          (insert-text-button
           (file-name-nondirectory file)
           'follow-link t
           'face 'thesis-dashboard-chapter-link-face
           'help-echo file
           'action (let ((path file))
                     (lambda (_) (find-file path))))
          (insert "\n"))
      (insert (propertize "  No recent research files.\n"
                          'face 'thesis-dashboard-muted-face))))
  (insert "\n"))

(defun thesis-workspace--render-dashboard-buffer ()
  "Render the left dashboard without its embedded agenda."
  (let* ((agenda (thesis-dashboard--collect-agenda))
         (word-state (thesis-dashboard--update-word-history))
         (buffer (get-buffer-create thesis-dashboard-buffer-name)))
    (setq thesis-dashboard--agenda-cache agenda)
    (with-current-buffer buffer
      (let ((inhibit-read-only t))
        (erase-buffer)
        (remove-overlays)
        (setq thesis-dashboard--cards nil)
        (thesis-dashboard-mode)
        (thesis-dashboard--apply-scandi-faces)
        (insert "\n")
        (thesis-dashboard--insert-scandi-header)
        (insert "\n")
        (thesis-dashboard--insert-command-bar)
        (thesis-dashboard--insert-workspace-shortcuts)
        (thesis-dashboard--insert-workspace-guide)
        (thesis-dashboard--insert-focus-rules)
        (thesis-dashboard--insert-current-focus)
        (thesis-dashboard--insert-architecture-review)
        (thesis-dashboard--insert-stats word-state)
        (thesis-dashboard--insert-deliverables agenda)
        (thesis-dashboard--insert-today-scheduled agenda)
        (thesis-dashboard--insert-needs-attention agenda)
        (thesis-dashboard--insert-life agenda)
        (thesis-dashboard--insert-progress)
        (thesis-dashboard--insert-literature)
        (thesis-dashboard--insert-parking-lot)
        (thesis-workspace--insert-recent)
        (thesis-dashboard--insert-footer)
        (thesis-dashboard--apply-cards)
        (goto-char (point-min))))
    buffer))


(defun thesis-workspace--split-windows ()
  (delete-other-windows)
  (let* ((left (selected-window))
         (frame-width (window-total-width left))
         (left-width (max 50
                          (floor (* frame-width
                                    (- 1 thesis-workspace-right-width)))))
         (right (split-window left left-width 'right))
         (right-height (window-total-height right))
         (agenda-height (max 12
                             (floor (* right-height
                                       thesis-workspace-agenda-height))))
         (deft (split-window right agenda-height 'below)))
    (setq thesis-workspace--left-window left
          thesis-workspace--agenda-window right
          thesis-workspace--deft-window deft)))

(defun thesis-workspace--activate-pane-mode ()
  (dolist (window (list thesis-workspace--left-window
                        thesis-workspace--agenda-window
                        thesis-workspace--deft-window))
    (when (window-live-p window)
      (with-current-buffer (window-buffer window)
        (thesis-workspace-pane-mode 1)))))

(defun thesis-workspace-open (&optional writing-only)
  "Open the three-pane thesis workspace.
With WRITING-ONLY, use the focused writing agenda."
  (interactive)
  (unless thesis-workspace--saved-window-config
    (setq thesis-workspace--saved-window-config
          (current-window-configuration)))
  (setq thesis-workspace--writing-only writing-only)
  (thesis-workspace--split-windows)

  ;; Left: dashboard
  (let ((buffer (thesis-workspace--render-dashboard-buffer)))
    (set-window-buffer thesis-workspace--left-window buffer)
    (with-current-buffer buffer
      (thesis-workspace--pane-header
       "THESIS DASHBOARD"
       (if writing-only "Writing mode" "Mission control"))))

  ;; Right top: generate the real Org Agenda directly in this pane.
  (select-window thesis-workspace--agenda-window)
  (if writing-only
      (thesis-workspace-writing-agenda)
    (thesis-workspace-agenda))
  (setq thesis-workspace--agenda-window (selected-window))
  (with-current-buffer (window-buffer thesis-workspace--agenda-window)
    (thesis-workspace--pane-header
     "ORG AGENDA"
     (if writing-only "Deliverables + writing" "Grouped work queue")))

  ;; Right bottom: actual Deft
  (select-window thesis-workspace--deft-window)
  (let* ((filter
          (when writing-only
            (or (and (boundp 'org-clock-current-task)
                     org-clock-current-task)
                "chapter")))
         (buffer
          (save-window-excursion
            (thesis-workspace--deft-buffer filter))))
    (set-window-buffer thesis-workspace--deft-window buffer)
    (with-current-buffer buffer
      (thesis-workspace--pane-header
       "DEFT"
       (if filter (format "Filter: %s" filter) "Notes search"))))

  (thesis-workspace--activate-pane-mode)
  (select-window thesis-workspace--left-window))

(defun thesis-workspace ()
  "Open the standard thesis workspace."
  (interactive)
  (thesis-workspace-open nil))

(defun thesis-workspace-writing-mode ()
  "Open the writing-focused thesis workspace."
  (interactive)
  (thesis-workspace-open t))

(defun thesis-workspace-refresh ()
  "Refresh dashboard and agenda while keeping the layout."
  (interactive)
  (thesis-workspace-open thesis-workspace--writing-only))

(defun thesis-workspace-cycle-pane ()
  "Cycle Dashboard → Agenda → Deft."
  (interactive)
  (let* ((windows
          (cl-remove-if-not
           #'window-live-p
           (list thesis-workspace--left-window
                 thesis-workspace--agenda-window
                 thesis-workspace--deft-window)))
         (current (selected-window))
         (index (cl-position current windows)))
    (select-window
     (nth (mod (1+ (or index -1)) (length windows))
          windows))))

(defun thesis-workspace-cycle-pane-backward ()
  "Cycle backward through workspace panes."
  (interactive)
  (let* ((windows
          (cl-remove-if-not
           #'window-live-p
           (list thesis-workspace--left-window
                 thesis-workspace--agenda-window
                 thesis-workspace--deft-window)))
         (current (selected-window))
         (index (cl-position current windows)))
    (select-window
     (nth (mod (1- (or index 0)) (length windows))
          windows))))

(defun thesis-workspace-focus-dashboard ()
  (interactive)
  (when (window-live-p thesis-workspace--left-window)
    (select-window thesis-workspace--left-window)))

(defun thesis-workspace-focus-agenda ()
  (interactive)
  (when (window-live-p thesis-workspace--agenda-window)
    (select-window thesis-workspace--agenda-window)))

(defun thesis-workspace-focus-deft ()
  (interactive)
  (when (window-live-p thesis-workspace--deft-window)
    (select-window thesis-workspace--deft-window)))

(defun thesis-workspace-quit ()
  "Restore the window configuration that preceded the workspace."
  (interactive)
  (if thesis-workspace--saved-window-config
      (progn
        (set-window-configuration thesis-workspace--saved-window-config)
        (setq thesis-workspace--saved-window-config nil))
    (delete-other-windows)))

(defvar thesis-workspace-pane-mode-map
  (let ((map (make-sparse-keymap)))
    (define-key map (kbd "TAB") #'thesis-workspace-cycle-pane)
    (define-key map (kbd "<backtab>") #'thesis-workspace-cycle-pane-backward)
    (define-key map (kbd "C-c C-t") #'thesis-workspace-cycle-pane)
    (define-key map (kbd "C-c C-w") #'thesis-workspace-writing-mode)
    (define-key map (kbd "C-c C-r") #'thesis-workspace-refresh)
    (define-key map (kbd "C-c C-q") #'thesis-workspace-quit)
    (define-key map (kbd "C-c C-d") #'thesis-workspace-focus-dashboard)
    (define-key map (kbd "C-c C-a") #'thesis-workspace-focus-agenda)
    (define-key map (kbd "C-c C-s") #'thesis-workspace-focus-deft)
    map))

(define-minor-mode thesis-workspace-pane-mode
  "Local navigation keys for thesis workspace panes."
  :lighter " TW"
  :keymap thesis-workspace-pane-mode-map)

(provide 'thesis-workspace-layout)
;;; thesis-workspace-layout.el ends here
