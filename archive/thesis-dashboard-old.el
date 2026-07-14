;;; thesis-dashboard.el --- Thesis dashboard with automatic statistics -*- lexical-binding: t; -*-

(require 'org)
(require 'org-agenda)
(require 'cl-lib)
(require 'subr-x)

(defgroup thesis-dashboard nil
  "A focused dashboard for thesis work."
  :group 'org)

(defcustom thesis-dashboard-plan-file
  (expand-file-name "~/org/journals/thesis_50day_plan.org")
  "Org file containing the thesis completion plan."
  :type 'file)

(defcustom thesis-dashboard-journal-file
  (expand-file-name "~/org/journals/journal.org")
  "Org journal used to calculate the writing streak."
  :type 'file)

(defcustom thesis-dashboard-writing-files nil
  "Files whose word-count changes should count as thesis writing.

Set this in config.el, for example:

  (setq thesis-dashboard-writing-files
        '(\"~/thesis/chapter1.tex\"
          \"~/thesis/chapter2.tex\"
          \"~/thesis/chapter3.tex\"))

Directories are also accepted and are searched recursively for .org,
.tex, .md, and .txt files."
  :type '(repeat file))

(defcustom thesis-dashboard-stats-file
  (expand-file-name "~/.config/doom/.thesis-dashboard-stats.el")
  "Internal file used to store daily word-count snapshots."
  :type 'file)

(defcustom thesis-dashboard-title
  "Christina's Thesis Dashboard"
  "Dashboard title."
  :type 'string)

(defcustom thesis-dashboard-category-symbols
  '(("WORK" . "🧪")
    ("Work" . "🧪")
    ("Life" . "🏡")
    ("PhD" . "🧠")
    ("PhD Tasks" . "🧠")
    ("PhD Diary" . "📓")
    ("Writing" . "✍")
    ("Teaching" . "✏")
    ("READ" . "📚")
    ("MEETING" . "👥")
    ("URGENT" . "🔥")
    ("CODE" . "💻")
    ("Calendar" . "📅"))
  "Symbols shown before agenda categories."
  :type '(alist :key-type string :value-type string))

(defface thesis-dashboard-title-face
  '((t (:inherit org-level-1 :height 1.35 :weight bold)))
  "Title face.")

(defface thesis-dashboard-section-face
  '((t (:inherit org-level-2 :height 1.1 :weight bold)))
  "Section heading face.")

(defface thesis-dashboard-muted-face
  '((t (:inherit shadow)))
  "Muted text face.")

(defface thesis-dashboard-progress-face
  '((t (:inherit success :weight bold)))
  "Progress face.")

(defface thesis-dashboard-subtitle-face
  '((t (:inherit shadow :height 0.95 :slant italic)))
  "Subtitle face.")

(defface thesis-dashboard-label-face
  '((t (:inherit font-lock-keyword-face :weight semi-bold)))
  "Label face.")

(defface thesis-dashboard-value-face
  '((t (:inherit default :weight semi-bold)))
  "Value face.")

(defface thesis-dashboard-button-face
  '((t (:inherit link :weight semi-bold :box (:line-width 1))))
  "Button face.")

(defvar thesis-dashboard-buffer-name "*Thesis Dashboard*")

(defun thesis-dashboard--hide-modeline ()
  "Hide the mode line in the dashboard buffer."
  (setq-local mode-line-format nil))

(defun thesis-dashboard--header-line ()
  "Return the dashboard header line."
  (let ((left "  THESIS OS")
        (right (format-time-string "%A, %d %B %Y  ")))
    (concat
     (propertize left 'face '(:weight light :height 1.0))
     (propertize " "
                 'display `(space :align-to
                                  (- right ,(+ 2 (length right)))))
     (propertize right 'face '(:weight light :height 0.9)))))

(defun thesis-dashboard--centered-line (text &optional face)
  "Insert TEXT centred in the current window."
  (let* ((width (max 46 (window-body-width)))
         (padding (max 0 (/ (- width (string-width text)) 2))))
    (insert (make-string padding ?\s))
    (insert (if face (propertize text 'face face) text))
    (insert "\n")))

(defun thesis-dashboard--blank-line ()
  (insert "\n"))

(defun thesis-dashboard--separator ()
  (concat (make-string 54 ?─) "\n"))

(defun thesis-dashboard--org-heading-lines (file heading)
  "Return immediate list items below HEADING in FILE."
  (when (file-exists-p file)
    (with-current-buffer (find-file-noselect file)
      (org-with-wide-buffer
       (goto-char (point-min))
       (when (re-search-forward
              (format "^\\*+ %s[ \t]*$" (regexp-quote heading))
              nil t)
         (let ((end (save-excursion (org-end-of-subtree t t)))
               lines)
           (forward-line 1)
           (while (< (point) end)
             (when (looking-at "^[ \t]*[-+] \\(\\[[ X-]\\] \\)?\\(.*\\)$")
               (push (string-trim (match-string 2)) lines))
             (forward-line 1))
           (nreverse lines)))))))

(defun thesis-dashboard--todo-items-by-tag (tag &optional max-items)
  "Return open TODO entries carrying TAG from the thesis plan."
  (let (items)
    (when (file-exists-p thesis-dashboard-plan-file)
      (with-current-buffer (find-file-noselect thesis-dashboard-plan-file)
        (org-with-wide-buffer
         (goto-char (point-min))
         (while (re-search-forward org-heading-regexp nil t)
           (let ((todo (org-get-todo-state))
                 (tags (org-get-tags))
                 (title (org-get-heading t t t t)))
             (when (and todo
                        (not (member todo org-done-keywords))
                        (member tag tags))
               (push (format "%-5s %s" todo title) items)))))))
    (setq items (nreverse items))
    (if max-items
        (cl-subseq items 0 (min max-items (length items)))
      items)))


(defun thesis-dashboard--date-only (timestamp)
  "Extract YYYY-MM-DD from an Org TIMESTAMP string."
  (when (and timestamp
             (string-match "\\([0-9]\\{4\\}-[0-9]\\{2\\}-[0-9]\\{2\\}\\)"
                           timestamp))
    (match-string 1 timestamp)))

(defun thesis-dashboard--time-only (timestamp)
  "Extract HH:MM from an Org TIMESTAMP string."
  (when (and timestamp
             (string-match "\\([0-9]\\{2\\}:[0-9]\\{2\\}\\)"
                           timestamp))
    (match-string 1 timestamp)))

(defun thesis-dashboard--category-symbol (category)
  "Return the symbol associated with CATEGORY."
  (or (cdr (assoc-string category thesis-dashboard-category-symbols t))
      "•"))

(defun thesis-dashboard--agenda-entry-label (title timestamp category)
  "Format an agenda entry using TITLE, TIMESTAMP, and CATEGORY."
  (let* ((time (or (thesis-dashboard--time-only timestamp) ""))
         (cat (or category ""))
         (symbol (thesis-dashboard--category-symbol cat))
         (category-label
          (if (string-empty-p cat)
              symbol
            (format "%s  %s:" symbol cat))))
    (string-trim
     (format "%-5s %-17s %s"
             time
             category-label
             title))))

(defun thesis-dashboard--collect-agenda-sections ()
  "Collect agenda entries into Today, Overdue, Upcoming, and Completed sections."
  (let* ((today (format-time-string "%Y-%m-%d"))
         (week-end
          (format-time-string
           "%Y-%m-%d"
           (time-add (current-time) (days-to-time 7))))
         today-items
         overdue-items
         upcoming-items
         completed-items)

    (dolist (file (org-agenda-files t))
      (when (file-readable-p file)
        (with-current-buffer (find-file-noselect file)
          (org-with-wide-buffer
           (goto-char (point-min))
           (while (re-search-forward org-heading-regexp nil t)
             (let* ((title (org-get-heading t t t t))
                    (todo (org-get-todo-state))
                    (scheduled (org-entry-get (point) "SCHEDULED"))
                    (deadline (org-entry-get (point) "DEADLINE"))
                    (closed (org-entry-get (point) "CLOSED"))
                    (category (org-get-category))
                    (scheduled-date
                     (thesis-dashboard--date-only scheduled))
                    (deadline-date
                     (thesis-dashboard--date-only deadline))
                    (closed-date
                     (thesis-dashboard--date-only closed))
                    (active-date (or scheduled-date deadline-date))
                    (active-stamp (or scheduled deadline)))

               (cond
                ;; Completed today
                ((and closed-date
                      (string= closed-date today))
                 (push
                  (thesis-dashboard--agenda-entry-label
                   title closed category)
                  completed-items))

                ;; Ignore finished tasks elsewhere
                ((and todo (member todo org-done-keywords))
                 nil)

                ;; Today
                ((and active-date
                      (string= active-date today))
                 (push
                  (thesis-dashboard--agenda-entry-label
                   title active-stamp category)
                  today-items))

                ;; Overdue
                ((and active-date
                      (string< active-date today))
                 (push
                  (thesis-dashboard--agenda-entry-label
                   title active-stamp category)
                  overdue-items))

                ;; Upcoming within seven days
                ((and active-date
                      (string> active-date today)
                      (not (string> active-date week-end)))
                 (push
                  (format "%s  %s"
                          active-date
                          (thesis-dashboard--agenda-entry-label
                           title active-stamp category))
                  upcoming-items)))))))))

    (list
     :today (nreverse today-items)
     :overdue (nreverse overdue-items)
     :upcoming (sort (nreverse upcoming-items) #'string<)
     :completed (nreverse completed-items))))

(defun thesis-dashboard--insert-agenda-group (title items &optional warning)
  "Insert agenda group TITLE containing ITEMS."
  (insert
   (propertize
    (format "%s\n" title)
    'face
    (if warning
        '(:inherit error :weight bold)
      '(:inherit font-lock-keyword-face :weight bold))))
  (if items
      (dolist (item items)
        (insert (format "  %s\n" item)))
    (insert
     (propertize
      "  None\n"
      'face 'thesis-dashboard-muted-face)))
  (insert "\n"))
(defun thesis-dashboard--chapter-progress ()
  "Return chapter progress calculated from TODO states in the thesis plan."
  (let (rows)
    (when (file-exists-p thesis-dashboard-plan-file)
      (with-current-buffer (find-file-noselect thesis-dashboard-plan-file)
        (org-with-wide-buffer
         (goto-char (point-min))
         (while (re-search-forward
                 "^\\* \\(CHAPTER[[:space:]]+[0-9]+[^\n]*\\)$"
                 nil t)
           (let* ((chapter-title (match-string-no-properties 1))
                  (chapter-end (save-excursion (org-end-of-subtree t t)))
                  (total 0)
                  (done 0))
             (save-excursion
               (forward-line 1)
               (while (re-search-forward org-heading-regexp chapter-end t)
                 (let ((state (org-get-todo-state)))
                   (when state
                     (setq total (1+ total))
                     (when (member state org-done-keywords)
                       (setq done (1+ done)))))))
             (let* ((percent (if (> total 0)
                                 (round (* 100.0 (/ done (float total))))
                               0))
                    (label
                     (replace-regexp-in-string
                      "^CHAPTER[[:space:]]+" "Chapter "
                      (car (split-string chapter-title ":")))))
               (push (list :label label
                           :percent percent
                           :done done
                           :total total)
                     rows)))))))
    (nreverse rows)))

(defun thesis-dashboard--thesis-summary ()
  "Return aggregate chapter and TODO completion statistics."
  (let* ((rows (thesis-dashboard--chapter-progress))
         (chapters-total (length rows))
         (chapters-done
          (cl-count-if (lambda (row)
                         (= (plist-get row :percent) 100))
                       rows))
         (tasks-total
          (apply #'+ (mapcar (lambda (row) (plist-get row :total)) rows)))
         (tasks-done
          (apply #'+ (mapcar (lambda (row) (plist-get row :done)) rows)))
         (percent (if (> tasks-total 0)
                      (round (* 100.0 (/ tasks-done (float tasks-total))))
                    0)))
    (list :chapters-done chapters-done
          :chapters-total chapters-total
          :tasks-done tasks-done
          :tasks-total tasks-total
          :percent percent)))

(defun thesis-dashboard--expand-writing-files ()
  "Expand configured files and directories into a deduplicated file list."
  (let (files)
    (dolist (entry thesis-dashboard-writing-files)
      (let ((path (expand-file-name entry)))
        (cond
         ((file-regular-p path)
          (push path files))
         ((file-directory-p path)
          (dolist (file (directory-files-recursively
                         path "\\.\\(org\\|tex\\|md\\|txt\\)\\'"))
            (push file files))))))
    (delete-dups files)))


(defun thesis-dashboard--latex-document-body ()
  "Return the current buffer narrowed conceptually to document content.

If \\begin{document} is present, discard everything before it. If
\\end{document} is present, discard everything after it. Included chapter
files without document markers are processed in full."
  (let ((case-fold-search nil))
    (goto-char (point-min))
    (when (re-search-forward "\\\\begin{document}" nil t)
      (delete-region (point-min) (point)))
    (goto-char (point-min))
    (when (re-search-forward "\\\\end{document}" nil t)
      (delete-region (match-beginning 0) (point-max)))))

(defun thesis-dashboard--strip-latex-comments ()
  "Remove LaTeX comments while preserving escaped percent signs."
  (goto-char (point-min))
  (while (re-search-forward "\\(^\\|[^\\\\]\\)%.*$" nil t)
    (replace-match (match-string 1) t t)))

(defun thesis-dashboard--strip-latex-environment (environment)
  "Remove every ENVIRONMENT block from the current buffer."
  (let ((case-fold-search nil)
        (pattern
         (format
          "\\\\begin{%s}\\(?:.\\|\n\\)*?\\\\end{%s}"
          (regexp-quote environment)
          (regexp-quote environment))))
    (goto-char (point-min))
    (while (re-search-forward pattern nil t)
      (replace-match " " t t))))

(defun thesis-dashboard--strip-latex ()
  "Remove non-prose LaTeX markup from the current buffer."
  (thesis-dashboard--latex-document-body)
  (thesis-dashboard--strip-latex-comments)

  ;; Environments that should not contribute to prose word counts.
  (dolist (environment
           '("equation" "equation\\*" "align" "align\\*" "alignat"
             "alignat\\*" "gather" "gather\\*" "multline" "multline\\*"
             "displaymath" "math" "figure" "figure\\*" "table" "table\\*"
             "tabular" "tabular\\*" "tikzpicture" "lstlisting" "verbatim"
             "Verbatim" "minted" "algorithm" "algorithmic" "thebibliography"))
    (thesis-dashboard--strip-latex-environment environment))

  ;; Display and inline mathematics.
  (goto-char (point-min))
  (while (re-search-forward "\\\\\\[\\(?:.\\|\n\\)*?\\\\\\]" nil t)
    (replace-match " " t t))
  (goto-char (point-min))
  (while (re-search-forward "\\\\\\(\\(?:.\\|\n\\)*?\\\\\\)" nil t)
    (replace-match " " t t))
  (goto-char (point-min))
  (while (re-search-forward "\\$\\$\\(?:.\\|\n\\)*?\\$\\$" nil t)
    (replace-match " " t t))
  (goto-char (point-min))
  (while (re-search-forward "\\$[^$\n]*\\$" nil t)
    (replace-match " " t t))

  ;; Commands whose arguments should be discarded entirely.
  (goto-char (point-min))
  (while
      (re-search-forward
       "\\\\\\(?:cite\\|citep\\|citet\\|parencite\\|textcite\\|autocite\\|footcite\\|nocite\\|ref\\|eqref\\|autoref\\|cref\\|Cref\\|pageref\\|label\\|index\\|gls\\|acrshort\\|acrlong\\|includegraphics\\|bibliography\\|addbibresource\\|input\\|include\\)\\*?\\(?:\\[[^]]*\\]\\)*{[^{}]*}"
       nil t)
    (replace-match " " t t))

  ;; Formatting and structural commands: keep visible text in braces.
  ;; Repeated passes handle simple nested formatting.
  (dotimes (_ 4)
    (goto-char (point-min))
    (while
        (re-search-forward
         "\\\\\\(?:section\\|subsection\\|subsubsection\\|paragraph\\|subparagraph\\|chapter\\|part\\|title\\|author\\|caption\\|textbf\\|textit\\|texttt\\|textrm\\|textsf\\|textsc\\|emph\\|underline\\|mbox\\|makebox\\|footnote\\)\\*?\\(?:\\[[^]]*\\]\\)*{\\([^{}]*\\)}"
         nil t)
      (replace-match "\\1" t nil)))

  ;; Remove remaining commands, optional arguments, braces, and separators.
  (goto-char (point-min))
  (while (re-search-forward "\\\\[A-Za-z@]+\\*?\\(?:\\[[^]]*\\]\\)*" nil t)
    (replace-match " " t t))
  (goto-char (point-min))
  (while (re-search-forward "\\\\." nil t)
    (replace-match " " t t))
  (goto-char (point-min))
  (while (re-search-forward "[{}~&_^#]" nil t)
    (replace-match " " t t))

  ;; Collapse whitespace.
  (goto-char (point-min))
  (while (re-search-forward "[ \t\n\r]+" nil t)
    (replace-match " " t t)))

(defun thesis-dashboard--file-word-count (file)
  "Return an approximate readable-prose word count for LaTeX FILE."
  (condition-case nil
      (with-temp-buffer
        (insert-file-contents file)
        (thesis-dashboard--strip-latex)
        (count-words (point-min) (point-max)))
    (error 0)))

(defun thesis-dashboard--current-word-counts ()
  "Return an alist of thesis files and their current word counts."
  (mapcar (lambda (file)
            (cons file (thesis-dashboard--file-word-count file)))
          (thesis-dashboard--expand-writing-files)))

(defun thesis-dashboard--total-readable-words ()
  "Return total readable prose words across configured thesis files."
  (apply #'+ (mapcar #'cdr (thesis-dashboard--current-word-counts))))

(defun thesis-dashboard--read-stats-state ()
  "Read the internal statistics state."
  (when (file-exists-p thesis-dashboard-stats-file)
    (condition-case nil
        (with-temp-buffer
          (insert-file-contents thesis-dashboard-stats-file)
          (read (current-buffer)))
      (error nil))))

(defun thesis-dashboard--write-stats-state (state)
  "Persist internal statistics STATE."
  (make-directory (file-name-directory thesis-dashboard-stats-file) t)
  (with-temp-file thesis-dashboard-stats-file
    (let ((print-length nil)
          (print-level nil))
      (prin1 state (current-buffer)))))

(defun thesis-dashboard--words-today ()
  "Return words added today, based on a daily baseline snapshot.

The first dashboard opening on a new day establishes the baseline, so the
display begins at zero and increases as configured thesis files grow."
  (let* ((today (format-time-string "%Y-%m-%d"))
         (counts (thesis-dashboard--current-word-counts))
         (state (thesis-dashboard--read-stats-state))
         (state-date (plist-get state :date))
         (baseline (plist-get state :baseline)))
    (unless (and state (equal state-date today))
      (setq baseline counts
            state (list :date today :baseline counts))
      (thesis-dashboard--write-stats-state state))
    (let ((delta 0))
      (dolist (pair counts)
        (let* ((file (car pair))
               (current (cdr pair))
               (start (or (cdr (assoc file baseline)) current)))
          (setq delta (+ delta (- current start)))))
      (max 0 delta))))

(defun thesis-dashboard--journal-dates ()
  "Return distinct ISO dates found in the journal."
  (let (dates)
    (when (file-exists-p thesis-dashboard-journal-file)
      (with-temp-buffer
        (insert-file-contents thesis-dashboard-journal-file)
        (goto-char (point-min))
        ;; Supports ISO dates in headings, timestamps, or datetrees.
        (while (re-search-forward
                "\\b\\([0-9]\\{4\\}-[0-9]\\{2\\}-[0-9]\\{2\\}\\)\\b"
                nil t)
          (push (match-string 1) dates))))
    (delete-dups dates)))

(defun thesis-dashboard--date-minus-days (date days)
  "Return DATE minus DAYS as YYYY-MM-DD."
  (format-time-string
   "%Y-%m-%d"
   (time-subtract
    (date-to-time (concat date " 12:00"))
    (days-to-time days))))

(defun thesis-dashboard--writing-streak ()
  "Return consecutive journal-entry days ending today or yesterday."
  (let* ((dates (thesis-dashboard--journal-dates))
         (today (format-time-string "%Y-%m-%d"))
         (start (if (member today dates)
                    today
                  (thesis-dashboard--date-minus-days today 1)))
         (streak 0)
         (cursor start))
    (while (member cursor dates)
      (setq streak (1+ streak)
            cursor (thesis-dashboard--date-minus-days cursor 1)))
    streak))

(defun thesis-dashboard--progress-bar (percent)
  "Return a ten-cell text progress bar for PERCENT."
  (let* ((clamped (max 0 (min 100 percent)))
         (filled (round (/ clamped 10.0)))
         (empty (- 10 filled)))
    (if (= clamped 100)
        "✓"
      (concat (make-string filled ?▓)
              (make-string empty ?░)
              (format " %d%%" clamped)))))

(defun thesis-dashboard--insert-section (icon title)
  (insert (propertize (format "%s  %s\n" icon title)
                      'face 'thesis-dashboard-section-face))
  (insert (propertize (make-string 54 ?─)
                      'face 'thesis-dashboard-muted-face))
  (insert "\n"))

(defun thesis-dashboard--button (label function &rest args)
  (insert-text-button
   (format " %s " label)
   'action (lambda (_) (apply function args))
   'follow-link t
   'face 'thesis-dashboard-button-face)
  (insert "  "))

(defun thesis-dashboard--insert-stat (label value)
  "Insert one aligned statistics row."
  (insert (propertize (format "%-24s" label)
                      'face 'thesis-dashboard-label-face))
  (insert (propertize value
                      'face 'thesis-dashboard-value-face))
  (insert "\n"))

(defun thesis-dashboard-open-file (file)
  (find-file file))

(defun thesis-dashboard ()
  "Open or refresh the thesis dashboard."
  (interactive)
  (let ((buffer (get-buffer-create thesis-dashboard-buffer-name)))
    (with-current-buffer buffer
      (let ((inhibit-read-only t))
        (erase-buffer)
        (special-mode)
        (setq-local truncate-lines t)
        (setq-local cursor-type nil)
        (setq-local header-line-format '(:eval (thesis-dashboard--header-line)))
        (thesis-dashboard--hide-modeline)
        (when (fboundp 'visual-line-mode)
          (visual-line-mode 1))
        (when (fboundp 'olivetti-mode)
          (olivetti-mode 1))

        (insert "\n")
        (thesis-dashboard--centered-line
         thesis-dashboard-title
         'thesis-dashboard-title-face)
        (thesis-dashboard--centered-line
         "Write first. Read to solve a writing problem. Redesign only on review day."
         'thesis-dashboard-subtitle-face)
        (insert "\n")

        (thesis-dashboard--insert-section "🎯" "Today's Deliverable")
        (let ((items (thesis-dashboard--org-heading-lines
                      thesis-dashboard-plan-file "Today's Deliverable")))
          (if items
              (dolist (item items) (insert (format "□ %s\n" item)))
            (insert (propertize
                     "No '* Today's Deliverable' section found in thesis plan.\n"
                     'face 'thesis-dashboard-muted-face))))
        (insert "\n")

        (insert (thesis-dashboard--separator))
        (thesis-dashboard--insert-section "📅" "Agenda")
        (let ((sections (thesis-dashboard--collect-agenda-sections)))
          (thesis-dashboard--insert-agenda-group
           "TODAY"
           (plist-get sections :today))
          (thesis-dashboard--insert-agenda-group
           "OVERDUE"
           (plist-get sections :overdue)
           t)
          (thesis-dashboard--insert-agenda-group
           "UPCOMING · NEXT 7 DAYS"
           (plist-get sections :upcoming))
          (thesis-dashboard--insert-agenda-group
           "COMPLETED TODAY"
           (plist-get sections :completed)))
        (insert "\n")

        (insert (thesis-dashboard--separator))
        (thesis-dashboard--insert-section "📖" "Literature Queue")
        (let ((items (thesis-dashboard--todo-items-by-tag "literature" 6)))
          (if items
              (dolist (item items) (insert item "\n"))
            (insert (propertize
                     "No open :literature: tasks found in thesis plan.\n"
                     'face 'thesis-dashboard-muted-face))))
        (insert "\n")

        (insert (thesis-dashboard--separator))
        (thesis-dashboard--insert-section "✍" "Current Writing")
        (let ((rows (thesis-dashboard--chapter-progress)))
          (if rows
              (dolist (row rows)
                (insert
                 (format "%-12s %s\n"
                         (plist-get row :label)
                         (propertize
                          (thesis-dashboard--progress-bar
                           (plist-get row :percent))
                          'face 'thesis-dashboard-progress-face))))
            (insert (propertize
                     "No chapter TODOs found in thesis plan.\n"
                     'face 'thesis-dashboard-muted-face))))
        (insert "\n")

        (insert (thesis-dashboard--separator))
        (thesis-dashboard--insert-section "🧠" "Architecture Parking Lot")
        (let ((items (thesis-dashboard--todo-items-by-tag "architecture" 6)))
          (if items
              (dolist (item items)
                (insert
                 (format "• %s\n"
                         (replace-regexp-in-string
                          "^\\(?:TODO\\|NEXT\\|WAIT\\)[ \t]+" "" item))))
            (insert (propertize
                     "No open :architecture: tasks found in thesis plan.\n"
                     'face 'thesis-dashboard-muted-face))))
        (insert "\n")

        (insert (thesis-dashboard--separator))
        (thesis-dashboard--insert-section "📊" "Thesis Stats")
        (let* ((summary (thesis-dashboard--thesis-summary))
               (total-words (thesis-dashboard--total-readable-words))
               (words (thesis-dashboard--words-today))
               (streak (thesis-dashboard--writing-streak)))
          (thesis-dashboard--insert-stat
           "Readable thesis words"
           (format "%s" total-words))
          (thesis-dashboard--insert-stat
           "Words written today"
           (number-to-string words))
          (thesis-dashboard--insert-stat
           "Writing streak"
           (format "%d days" streak))
          (thesis-dashboard--insert-stat
           "Chapters completed"
           (format "%d/%d"
                   (plist-get summary :chapters-done)
                   (plist-get summary :chapters-total)))
          (thesis-dashboard--insert-stat
           "Thesis complete"
           (thesis-dashboard--progress-bar
            (plist-get summary :percent))))
        (when (null thesis-dashboard-writing-files)
          (insert
           (propertize
            "\nSet `thesis-dashboard-writing-files' to enable word tracking.\n"
            'face 'thesis-dashboard-muted-face)))
        (insert "\n")

        (insert (thesis-dashboard--separator))
        (insert (propertize "QUICK ACTIONS\n"
                            'face 'thesis-dashboard-section-face))
        (insert "\n")
        (thesis-dashboard--button
         "Open thesis plan"
         #'thesis-dashboard-open-file thesis-dashboard-plan-file)
        (thesis-dashboard--button
         "Open journal"
         #'thesis-dashboard-open-file thesis-dashboard-journal-file)
        (thesis-dashboard--button
         "Refresh"
         #'thesis-dashboard)
        (insert "\n\n")
        (insert (propertize
                 "SPC t d  Thesis dashboard"
                 'face 'thesis-dashboard-muted-face))
        (insert "\n")
        (goto-char (point-min))))
    (pop-to-buffer buffer)))

(provide 'thesis-dashboard)
;;; thesis-dashboard.el ends here
