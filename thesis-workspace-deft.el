;;; thesis-workspace-deft.el --- Deft pane -*- lexical-binding: t; -*-

(defcustom thesis-workspace-deft-directory "~/org/notes/"
  "Directory searched by Deft."
  :type 'directory)

(defun thesis-workspace--deft-buffer (&optional filter)
  "Open Deft and return its buffer.  FILTER when non-nil."
  (unless (require 'deft nil t)
    (user-error "Deft is not installed. Add (package! deft) to packages.el"))
  (setq deft-directory (expand-file-name thesis-workspace-deft-directory)
        deft-recursive t
        deft-extensions '("org" "md" "txt")
        deft-use-filename-as-title t)
  (let ((display-buffer-alist
         '(("\\*Deft\\*"
            (display-buffer-reuse-window display-buffer-same-window)))))
    (deft)
    (when (and filter (fboundp 'deft-filter))
      (deft-filter filter t)))
  (get-buffer "*Deft*"))

(provide 'thesis-workspace-deft)
;;; thesis-workspace-deft.el ends here
