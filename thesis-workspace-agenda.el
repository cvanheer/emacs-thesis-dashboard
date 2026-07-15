;;; thesis-workspace-agenda.el --- Grouped thesis agenda -*- lexical-binding: t; -*-

(require 'org)
(require 'org-agenda)
(require 'cl-lib)

(defgroup thesis-workspace nil
  "Christina's thesis workspace."
  :group 'org)

(defcustom thesis-workspace-agenda-key "T"
  "Custom command key used for the full workspace agenda."
  :type 'string)

(defcustom thesis-workspace-writing-agenda-key "W"
  "Custom command key used for writing-only mode."
  :type 'string)

(defcustom thesis-workspace-agenda-files
  '("~/org/journals/PhD_tasks.org"
    "~/org/journals/thesis_50day_plan.org"
    "~/org/journals/workflow.org"
    "~/org/journals/journal.org"
    "~/.config/doom/calendar/christina_diary.org")
  "Files used in the normal workspace agenda."
  :type '(repeat file))

(defcustom thesis-workspace-meeting-notes-directory
  "~/org/notes/"
  "Directory scanned recursively for scheduled MEETING entries."
  :type 'directory)

(defun thesis-workspace--agenda-files ()
  "Return normal workspace agenda files that currently exist."
  (cl-remove-if-not
   #'file-exists-p
   (mapcar #'expand-file-name thesis-workspace-agenda-files)))

(defun thesis-workspace--meeting-note-files ()
  "Return all Org files beneath the meeting-notes directory."
  (let ((directory
         (expand-file-name thesis-workspace-meeting-notes-directory)))
    (when (file-directory-p directory)
      (directory-files-recursively directory "\\.org\\'"))))

(defun thesis-workspace--all-meeting-files ()
  "Return normal agenda files plus note files, without duplicates."
  (delete-dups
   (append
    (thesis-workspace--agenda-files)
    (thesis-workspace--meeting-note-files))))

(defun thesis-workspace--require-super-agenda ()
  "Load org-super-agenda or raise a useful error."
  (unless (require 'org-super-agenda nil t)
    (user-error
     "org-super-agenda is missing. Add (package! org-super-agenda), run doom sync, and restart")))

(defconst thesis-workspace-super-agenda-groups
  '((:name "🔴 Overdue" :deadline past :order 1)
    (:name "🔥 Today's Deliverables" :date today :order 2)
    (:name "✍️ Deep Writing" :category "Writing" :order 3)
    (:name "📚 Literature Review" :todo "READ" :order 4)
    (:name "✏️ Paper Edits" :todo "PAPER EDITS" :order 5)
    (:name "📊 Analysis & Coding" :category "CODE" :order 6)
    (:name "🧠 Architecture / Ideas"
     :regexp "\\b\\(architecture\\|outline\\|structure\\|idea\\|parking lot\\|future work\\)\\b"
     :order 7)
    (:name "🧪 Experiments & Simulations"
     :regexp "\\b\\(simulation\\|experiment\\|Kalman\\|model comparison\\|posterior predictive\\|PPC\\)\\b"
     :order 8)
    (:name "📅 Meetings" :todo "MEETING" :order 9)
    (:name "📧 Waiting On" :todo "WAITING" :order 10)
    (:name "🌱 Personal" :category "Life" :order 11)
    (:name "🗓 Upcoming Deadlines" :deadline future :order 12)
    (:name "📥 Other" :anything t :order 99)))

(defconst thesis-workspace-writing-super-agenda-groups
  '((:name "🔥 Today's Deliverables" :date today :order 1)
    (:name "✍️ Deep Writing" :category "Writing" :order 2)
    (:name "📚 Literature Review" :todo "READ" :order 3)
    (:name "✏️ Paper Edits" :todo "PAPER EDITS" :order 4)
    (:discard (:anything t))))

(defun thesis-workspace-install-agenda-commands ()
  "Install the full and writing-only workspace agenda commands."
  (interactive)
  (let* ((meeting-files (thesis-workspace--all-meeting-files))
         (normal-files (thesis-workspace--agenda-files))

         (full
          `(,thesis-workspace-agenda-key
            "Thesis Workspace"

            ((agenda ""
                     ((org-agenda-files ',normal-files)
                      (org-agenda-span 1)
                      (org-agenda-start-day "0d")
                      (org-agenda-overriding-header "📅 Calendar Today")))

             (tags-todo "TODO=\"MEETING\"+SCHEDULED=\"<today>\""
                        ((org-agenda-files ',meeting-files)
                         (org-agenda-overriding-header "👥 Meetings Today")
                         (org-agenda-prefix-format
                          " %(my-org-agenda-category-emoji) %?-11t %-13:c %s")))

             (alltodo ""
                      ((org-agenda-files ',normal-files)
                       (org-agenda-overriding-header "Thesis Work Queue")
                       (org-super-agenda-groups
                        ',thesis-workspace-super-agenda-groups))))

            ((org-agenda-start-on-weekday nil)
             (org-agenda-include-diary t)
             (org-agenda-start-with-log-mode t)
             (org-agenda-skip-scheduled-if-done t)
             (org-agenda-skip-deadline-if-done t)
             (org-agenda-block-separator nil)
             (org-agenda-compact-blocks t)
             (org-agenda-tags-column 0)
             (org-agenda-prefix-format
              " %(my-org-agenda-category-emoji) %?-11t %-13:c %s"))))

         (writing
          `(,thesis-workspace-writing-agenda-key
            "Thesis Writing Mode"

            ((alltodo ""
                      ((org-agenda-files ',normal-files)
                       (org-agenda-overriding-header "Writing Queue")
                       (org-super-agenda-groups
                        ',thesis-workspace-writing-super-agenda-groups))))

            ((org-agenda-start-on-weekday nil)
             (org-agenda-skip-scheduled-if-done t)
             (org-agenda-skip-deadline-if-done t)
             (org-agenda-block-separator nil)
             (org-agenda-compact-blocks t)
             (org-agenda-tags-column 0)
             (org-agenda-prefix-format
              " %(my-org-agenda-category-emoji) %?-11t %-13:c %s")))))

    (setq org-agenda-custom-commands
          (cons
           full
           (cons
            writing
            (cl-remove-if
             (lambda (entry)
               (member
                (car-safe entry)
                (list thesis-workspace-agenda-key
                      thesis-workspace-writing-agenda-key)))
             org-agenda-custom-commands))))))

(defun thesis-workspace--agenda-buffer (writing-only)
  "Create the grouped agenda in the selected window."
  (thesis-workspace--require-super-agenda)
  (let ((files (thesis-workspace--agenda-files)))
    (unless files
      (user-error
       "No workspace agenda files exist. Check thesis-workspace-agenda-files"))
    (thesis-workspace-install-agenda-commands)
    (let ((org-agenda-window-setup 'current-window)
          (org-agenda-sticky nil)
          (org-agenda-files files))
      (org-super-agenda-mode 1)
      (org-agenda
       nil
       (if writing-only
           thesis-workspace-writing-agenda-key
         thesis-workspace-agenda-key))
      (current-buffer))))

(defun thesis-workspace-agenda ()
  "Open the full grouped thesis agenda."
  (interactive)
  (thesis-workspace--agenda-buffer nil))

(defun thesis-workspace-writing-agenda ()
  "Open the writing-only grouped thesis agenda."
  (interactive)
  (thesis-workspace--agenda-buffer t))

(defun thesis-workspace-agenda-diagnose ()
  "Report agenda files, note files, and org-super-agenda availability."
  (interactive)
  (message
   "Agenda files: %S | Meeting note files: %d | org-super-agenda: %S"
   (thesis-workspace--agenda-files)
   (length (thesis-workspace--meeting-note-files))
   (locate-library "org-super-agenda")))

(provide 'thesis-workspace-agenda)
;;; thesis-workspace-agenda.el ends here
