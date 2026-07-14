;; Christina's Thesis Dashboard
;; Place thesis-dashboard.el in:
;; ~/.config/doom/packages/thesis-dashboard/thesis-dashboard.el

(after! org
  (load-file
   "/Users/chris/.config/doom/packages/thesis-dashboard/thesis-dashboard.el")

  (setq thesis-dashboard-plan-file
        "/Users/chris/org/journals/thesis_50day_plan.org"
        thesis-dashboard-journal-file
        "/Users/chris/org/journals/journal.org"
        thesis-dashboard-writing-files
        '("/Users/chris/PhD/PROJECTS/0.THESIS/3.THESIS_CURRENT/Chapters/")
        thesis-dashboard-submission-date
        "2026-10-13")

  (map! :leader
        (:prefix ("t" . "thesis")
         :desc "Open thesis dashboard" "d" #'thesis-dashboard
         :desc "Open thesis focus mode" "f" #'thesis-dashboard-focus-mode))

  ;; Open automatically at startup. Comment this line out if not wanted.
  (add-hook 'doom-after-init-hook #'thesis-dashboard))
