;; Christina's Thesis Workspace v2
;; Put the whole package directory at:
;; ~/.config/doom/packages/thesis-workspace/

(after! org
  (add-to-list 'load-path
               "/Users/chris/.config/doom/packages/thesis-workspace/")

  (require 'thesis-workspace)

  ;; Existing dashboard data
  (setq thesis-dashboard-plan-file
        "/Users/chris/org/journals/thesis_50day_plan.org"
        thesis-dashboard-journal-file
        "/Users/chris/org/journals/journal.org"
        thesis-dashboard-writing-files
        '("/Users/chris/PhD/PROJECTS/0.THESIS/3.THESIS_CURRENT/Chapters/")
        thesis-dashboard-chapter-directory
        "/Users/chris/PhD/PROJECTS/0.THESIS/3.THESIS_CURRENT/Chapters/"
        thesis-dashboard-assets-directory
        "/Users/chris/.config/doom/packages/thesis-workspace/assets/"
        thesis-dashboard-submission-date
        "2026-10-13")

  ;; Workspace data
  (setq thesis-workspace-agenda-files
        '("/Users/chris/org/journals/PhD_tasks.org"
          "/Users/chris/org/journals/thesis_50day_plan.org"
          "/Users/chris/org/journals/workflow.org"
          "/Users/chris/org/journals/journal.org"
          "/Users/chris/.config/doom/calendar/christina_diary.org")
        thesis-workspace-deft-directory
        "/Users/chris/org/notes/"
        thesis-workspace-right-width
        0.35
        thesis-workspace-agenda-height
        0.54)

  (thesis-workspace-install-agenda-commands)

  (map! :leader
        (:prefix ("t" . "thesis")
         :desc "Open thesis workspace" "w" #'thesis-workspace
         :desc "Writing workspace" "W" #'thesis-workspace-writing-mode
         :desc "Refresh workspace" "r" #'thesis-workspace-refresh
         :desc "Dashboard pane" "d" #'thesis-workspace-focus-dashboard
         :desc "Agenda pane" "a" #'thesis-workspace-focus-agenda
         :desc "Deft pane" "s" #'thesis-workspace-focus-deft
         :desc "Close workspace" "q" #'thesis-workspace-quit)))

;; Optional: open at startup
;; (add-hook 'doom-after-init-hook #'thesis-workspace)
