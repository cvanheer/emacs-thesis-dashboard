;;; thesis-dashboard.el --- Christina's thesis dashboard -*- lexical-binding: t; -*-

;; Version: 0.15-workspace-guide
;; Package-Requires: ((emacs "28.1") (org "9.5"))
;; Keywords: org, productivity, thesis
;; SPDX-License-Identifier: MIT

(require 'org)
(require 'org-agenda)
(require 'org-clock)
(require 'cl-lib)
(require 'subr-x)
(require 'button)
(require 'svg)

;; Compatibility helpers
(unless (fboundp 'string<=)
  (defun string<= (a b)
    (not (string-lessp b a))))

(unless (fboundp 'string>=)
  (defun string>= (a b)
    (not (string-lessp a b))))

(defgroup thesis-dashboard nil
  "A focused Org dashboard for thesis completion."
  :group 'org)

(defcustom thesis-dashboard-title
  "Christina's Thesis Dashboard"
  "Dashboard title."
  :type 'string)

(defcustom thesis-dashboard-assets-directory
  (expand-file-name
   "assets/"
   (file-name-directory (or load-file-name buffer-file-name)))
  "Directory containing Scandinavian botanical SVG assets."
  :type 'directory)

(defcustom thesis-dashboard-chapter-directory
  "~/PhD/PROJECTS/0.THESIS/3.THESIS_CURRENT/Chapters/"
  "Directory containing chapter .tex files."
  :type 'directory)

(defcustom thesis-dashboard-literature-hub-file
  "~/org/notes/main/phd_literature_review_tracker.org"
  "Central literature review tracker."
  :type 'file)

(defcustom thesis-dashboard-architecture-file
  "~/org/journals/phd_architecture.org"
  "PhD architecture and ideas file."
  :type 'file)

(defcustom thesis-dashboard-chapter-file-map nil
  "Optional explicit chapter-number to .tex file mapping."
  :type '(alist :key-type integer :value-type file))

(defcustom thesis-dashboard-scandi-theme t
  "When non-nil, use Scandinavian botanical styling."
  :type 'boolean)

(defcustom thesis-dashboard-card-width 108
  "Preferred text width for the dashboard."
  :type 'integer)

(defcustom thesis-dashboard-button-height 24
  "Height of SVG pill buttons."
  :type 'integer)

(defcustom thesis-dashboard-button-font-size 11
  "Font size used inside SVG pill buttons."
  :type 'integer)

(defcustom thesis-dashboard-upcoming-display-limit 6
  "Maximum upcoming items displayed."
  :type 'integer)

(defcustom thesis-dashboard-overdue-display-limit 6
  "Maximum overdue items displayed."
  :type 'integer)

(defcustom thesis-dashboard-life-categories
  '("Life" "Home" "Personal" "Health" "Finance" "Errands")
  "Org categories treated as life tasks on the dashboard."
  :type '(repeat string))

(defcustom thesis-dashboard-life-display-limit 7
  "Maximum number of life tasks displayed."
  :type 'integer)

(defcustom thesis-dashboard-needs-attention-limit 8
  "Maximum number of overdue non-life tasks displayed."
  :type 'integer)

(defcustom thesis-dashboard-use-native-agenda t
  "When non-nil, embed today's native Org Agenda."
  :type 'boolean)

(defcustom thesis-dashboard-title-font "Snell Roundhand"
  "Preferred title font."
  :type 'string)

(defcustom thesis-dashboard-serif-font "Baskerville"
  "Preferred serif heading font."
  :type 'string)

(defcustom thesis-dashboard-body-font "Iosevka"
  "Preferred body font."
  :type 'string)


(defcustom thesis-dashboard-submission-date "2026-10-13"
  "Submission date in YYYY-MM-DD format."
  :type 'string)

(defcustom thesis-dashboard-plan-file
  (expand-file-name "~/org/journals/thesis_50day_plan.org")
  "Org file containing the thesis plan."
  :type 'file)

(defcustom thesis-dashboard-journal-file
  (expand-file-name "~/org/journals/journal.org")
  "Journal file used to calculate writing streak."
  :type 'file)

(defcustom thesis-dashboard-writing-files
  '("~/PhD/PROJECTS/0.THESIS/3.THESIS_CURRENT/Chapters/")
  "Thesis files or directories used for readable word counting.
Directories are searched recursively for .tex files."
  :type '(repeat file))

(defcustom thesis-dashboard-state-file
  (expand-file-name "~/.config/doom/.thesis-dashboard-state.el")
  "Private state file for daily word-count baselines and history."
  :type 'file)

(defcustom thesis-dashboard-upcoming-limit 6
  "Maximum number of upcoming entries shown."
  :type 'integer)

(defcustom thesis-dashboard-category-symbols
  '(("WORK" . "🧪")
    ("Work" . "🧪")
    ("Life" . "🏡")
    ("PhD" . "🧠")
    ("PhD Tasks" . "🧠")
    ("PhD Diary" . "📓")
    ("Writing" . "✍")
    ("READ" . "📚")
    ("Teaching" . "✏")
    ("MEETING" . "👥")
    ("URGENT" . "🔥")
    ("CODE" . "💻")
    ("Calendar" . "📅"))
  "Category symbols used in the mini agenda."
  :type '(alist :key-type string :value-type string))

(defface thesis-dashboard-title-face
  '((t (:inherit org-level-1 :height 1.35 :weight bold)))
  "Title face.")

(defface thesis-dashboard-section-face
  '((t (:inherit org-level-2 :height 1.08 :weight bold)))
  "Section face.")

(defface thesis-dashboard-subtitle-face
  '((t (:inherit shadow :height 0.95 :slant italic)))
  "Subtitle face.")

(defface thesis-dashboard-muted-face
  '((t (:inherit shadow)))
  "Muted text face.")

(defface thesis-dashboard-progress-face
  '((t (:inherit success :weight bold)))
  "Progress face.")

(defface thesis-dashboard-warning-face
  '((t (:inherit warning :weight bold)))
  "Warning face.")

(defface thesis-dashboard-active-face
  '((t (:inherit success :weight bold)))
  "Active focus face.")



(defface thesis-dashboard-card-face
  '((t (:background "#f6eee4" :foreground "#3e403b" :extend t)))
  "Pastel card body face.")

(defface thesis-dashboard-card-header-face
  '((t (:background "#ddcee4" :foreground "#6f5c76"
        :weight semi-bold :height 1.10 :extend t)))
  "Lavender card header face.")

(defface thesis-dashboard-card-header-sage-face
  '((t (:background "#e7eee3" :foreground "#60705c"
        :weight semi-bold :height 1.10 :extend t)))
  "Sage card header face.")

(defface thesis-dashboard-card-header-rose-face
  '((t (:background "#f3e5e7" :foreground "#9a6f78"
        :weight semi-bold :height 1.10 :extend t)))
  "Rose card header face.")

(defface thesis-dashboard-card-header-blue-face
  '((t (:background "#e7edf3" :foreground "#65788b"
        :weight semi-bold :height 1.10 :extend t)))
  "Blue-grey card header face.")

(defface thesis-dashboard-journal-link-face
  '((t (:inherit link :foreground "#7b6384"
        :weight semi-bold :underline nil)))
  "Journal link face.")

(defface thesis-dashboard-chapter-link-face
  '((t (:inherit link :weight semi-bold)))
  "Clickable chapter file face.")

(defconst thesis-dashboard-buffer-name "*Thesis Dashboard*")
(defconst thesis-dashboard-focus-buffer-name "*Thesis Focus*")

(defvar thesis-dashboard--agenda-cache nil)
(defvar thesis-dashboard--timer nil)


;;; Scandinavian botanical UI

(defun thesis-dashboard--font-available-p (family)
  (and family (find-font (font-spec :family family))))

(defun thesis-dashboard--first-font (&rest families)
  (or (cl-find-if #'thesis-dashboard--font-available-p families)
      (face-attribute 'default :family nil t)))

(defun thesis-dashboard--apply-scandi-faces ()
  (when thesis-dashboard-scandi-theme
    (let ((title (thesis-dashboard--first-font
                  thesis-dashboard-title-font "Apple Chancery" "Georgia"))
          (serif (thesis-dashboard--first-font
                  thesis-dashboard-serif-font "Georgia" "Times New Roman"))
          (body (thesis-dashboard--first-font
                 thesis-dashboard-body-font
                 "Iosevka" "Fira Code" "SF Mono" "Menlo" "Monaco"
                 "Monospace")))
      (set-face-attribute 'thesis-dashboard-title-face nil
                          :family title :height 1.58 :weight 'normal
                          :foreground "#755d7a")
      (set-face-attribute 'thesis-dashboard-section-face nil
                          :family serif :height 1.10 :weight 'semi-bold
                          :foreground "#66745f")
      (set-face-attribute 'thesis-dashboard-subtitle-face nil
                          :family serif :height 0.95 :slant 'italic
                          :foreground "#8b8184")
      (set-face-attribute 'thesis-dashboard-progress-face nil
                          :foreground "#74876d" :weight 'bold)
      (set-face-attribute 'thesis-dashboard-muted-face nil
                          :foreground "#96918b")
      (set-face-attribute 'thesis-dashboard-active-face nil
                          :foreground "#6f8a68" :weight 'bold)
      (set-face-attribute 'thesis-dashboard-chapter-link-face nil
                          :foreground "#705b79" :weight 'semi-bold
                          :underline nil)
      (set-face-attribute 'thesis-dashboard-journal-link-face nil
                          :foreground "#7b6384" :weight 'semi-bold
                          :underline nil)
      (set-face-attribute 'default nil :family body))))

(defun thesis-dashboard--asset-file (name)
  (expand-file-name name thesis-dashboard-assets-directory))

(defun thesis-dashboard--insert-svg-asset (name &optional width)
  (let ((file (thesis-dashboard--asset-file name)))
    (when (and thesis-dashboard-scandi-theme
               (file-readable-p file)
               (image-type-available-p 'svg))
      (insert-image
       (create-image file 'svg nil :width (or width 620) :ascent 'center))
      (insert "\n"))))

(defun thesis-dashboard--insert-scandi-header ()
  (if thesis-dashboard-scandi-theme
      (thesis-dashboard--insert-svg-asset "botanical-header.svg" 720)
    (progn
      (thesis-dashboard--centered-line
       thesis-dashboard-title 'thesis-dashboard-title-face)
      (thesis-dashboard--centered-line
       (format "Submission: %s · %d days remaining"
               (thesis-dashboard--submission-label)
               (thesis-dashboard--days-remaining))
       'thesis-dashboard-subtitle-face))))

(defun thesis-dashboard--insert-scandi-divider ()
  (if thesis-dashboard-scandi-theme
      (thesis-dashboard--insert-svg-asset "botanical-divider.svg" 520)
    (insert (thesis-dashboard--separator))))

(defun thesis-dashboard--chapter-number (title)
  (when (string-match
         "\\(?:CHAPTER\\|Chapter\\)[[:space:]]+\\([0-9]+\\)"
         title)
    (string-to-number (match-string 1 title))))

(defun thesis-dashboard--chapter-file-candidates (chapter-number)
  (let* ((dir (expand-file-name thesis-dashboard-chapter-directory))
         (patterns
          (list
           (format "\\`chapter[_ -]*%d.*\\.tex\\'" chapter-number)
           (format "\\`ch[_ -]*%d.*\\.tex\\'" chapter-number)
           (format "\\`%d[_ -].*\\.tex\\'" chapter-number)
           (format "chapter.*%d.*\\.tex\\'" chapter-number))))
    (when (file-directory-p dir)
      (cl-remove-if-not
       (lambda (file)
         (cl-some
          (lambda (pattern)
            (string-match-p pattern
                            (downcase (file-name-nondirectory file))))
          patterns))
       (directory-files-recursively dir "\\.tex\\'")))))

(defun thesis-dashboard--chapter-file (title)
  (let* ((number (thesis-dashboard--chapter-number title))
         (mapped (and number
                      (cdr (assq number thesis-dashboard-chapter-file-map)))))
    (cond
     (mapped
      (let ((path (expand-file-name
                   mapped thesis-dashboard-chapter-directory)))
        (and (file-readable-p path) path)))
     (number
      (car (thesis-dashboard--chapter-file-candidates number)))
     (t nil))))

(defun thesis-dashboard--insert-chapter-file-link (label file)
  (if (and file (file-readable-p file))
      (insert-text-button
       label
       'follow-link t
       'face 'thesis-dashboard-chapter-link-face
       'chapter-file file
       'help-echo (format "Open %s" file)
       'action (lambda (button)
                 (find-file (button-get button 'chapter-file))))
    (insert label)))

(defun thesis-dashboard-open-chapter-file (file)
  "Open chapter FILE."
  (interactive "fChapter file: ")
  (find-file file))



(defvar thesis-dashboard--cards nil
  "Card regions recorded during dashboard rendering.")

;;; Pastel cards, native agenda, and daily journal

(defun thesis-dashboard--section-style (title)
  "Return (BODY-FACE HEADER-FACE RAIL-FACE) for card TITLE."
  (cond
   ((string-match-p "Overdue" title)
    (list 'thesis-dashboard-card-face
          'thesis-dashboard-card-header-rose-face
          '(:foreground "#c77d86" :background "#f6eee4")))
   ((string-match-p "Upcoming\\|Today" title)
    (list 'thesis-dashboard-card-face
          'thesis-dashboard-card-header-blue-face
          '(:foreground "#7695b0" :background "#f6eee4")))
   ((string-match-p
     "Current Focus\\|Current Writing\\|Thesis Stats\\|Workspace Shortcuts"
     title)
    (list 'thesis-dashboard-card-face
          'thesis-dashboard-card-header-sage-face
          '(:foreground "#7f9a76" :background "#f6eee4")))
   ((string-match-p
     "Architecture\\|Literature\\|Deliverable\\|How to Use\\|Focus Rules\\|Life"
     title)
    (list 'thesis-dashboard-card-face
          'thesis-dashboard-card-header-face
          '(:foreground "#8d6f96" :background "#f6eee4")))
   (t
    (list 'thesis-dashboard-card-face
          'thesis-dashboard-card-header-face
          '(:foreground "#9b8c80" :background "#f6eee4")))))

(defun thesis-dashboard--record-card (start body-start title)
  "Record one dashboard card."
  (push (list :start (copy-marker start)
              :body-start (copy-marker body-start)
              :title title)
        thesis-dashboard--cards))

(defun thesis-dashboard--apply-cards ()
  "Apply visible pastel card backgrounds and side rails."
  (let* ((cards (nreverse thesis-dashboard--cards))
         (starts (mapcar (lambda (card)
                           (marker-position (plist-get card :start)))
                         cards))
         (ends (append (cdr starts) (list (point-max)))))
    (cl-mapc
     (lambda (card end)
       (let* ((start (marker-position (plist-get card :start)))
              (body-start
               (marker-position (plist-get card :body-start)))
              (title (plist-get card :title))
              (style (thesis-dashboard--section-style title))
              (body-face (nth 0 style))
              (header-face (nth 1 style))
              (rail-face (nth 2 style))
              (header-overlay (make-overlay start body-start))
              (body-overlay (make-overlay body-start end))
              (header-prefix
               (concat
                (propertize "▌ " 'face rail-face)
                (propertize "  " 'face header-face)))
              (body-prefix
               (concat
                (propertize "▌ " 'face rail-face)
                (propertize "  " 'face body-face))))
         (overlay-put header-overlay 'face header-face)
         (overlay-put header-overlay 'evaporate t)
         (overlay-put header-overlay 'line-prefix header-prefix)
         (overlay-put header-overlay 'wrap-prefix header-prefix)

         (overlay-put body-overlay 'face body-face)
         (overlay-put body-overlay 'evaporate t)
         (overlay-put body-overlay 'line-prefix body-prefix)
         (overlay-put body-overlay 'wrap-prefix body-prefix)))
     cards ends)))

(defun thesis-dashboard-open-todays-journal ()
  (interactive)
  (let ((buffer (find-file-noselect thesis-dashboard-journal-file))
        (date (thesis-dashboard--today)))
    (pop-to-buffer buffer)
    (org-with-wide-buffer
     (goto-char (point-min))
     (if (re-search-forward
          (format "^\\*+ .*%s.*$" (regexp-quote date)) nil t)
         (progn
           (beginning-of-line)
           (org-show-context)
           (org-show-entry))
       (goto-char (point-max))
       (unless (bolp) (insert "\n"))
       (insert (format "* %s\n\n** Today's Deliverable\n- [ ] \n" date))
       (save-buffer)))))

(defun thesis-dashboard--journal-deliverables ()
  (let (items)
    (when (file-readable-p thesis-dashboard-journal-file)
      (with-current-buffer (find-file-noselect thesis-dashboard-journal-file)
        (org-with-wide-buffer
         (goto-char (point-min))
         (when (re-search-forward
                (format "^\\*+ .*%s.*$"
                        (regexp-quote (thesis-dashboard--today))) nil t)
           (let ((day-end (save-excursion (org-end-of-subtree t t))))
             (when (re-search-forward
                    "^\\*+ Today's Deliverable[ \t]*$" day-end t)
               (let ((end (save-excursion (org-end-of-subtree t t))))
                 (forward-line 1)
                 (while (< (point) end)
                   (when (looking-at
                          "^[ \t]*[-+] \\(?:\\[[ X-]\\] \\)?\\(.*\\)$")
                     (let ((item (string-trim (match-string 1))))
                       (unless (string-empty-p item)
                         (push item items))))
                   (forward-line 1)))))))))
    (nreverse items)))

(defun thesis-dashboard--native-agenda-snippet ()
  (let ((org-agenda-window-setup 'current-window)
        (org-agenda-span 1)
        (org-agenda-start-day "0d")
        (org-agenda-show-all-dates nil)
        (org-agenda-use-time-grid t)
        (org-agenda-start-with-log-mode t)
        (org-agenda-compact-blocks t)
        (org-agenda-block-separator nil)
        (org-agenda-prefix-format
         '((agenda . "  %?-12t %i %-14:c %s"))))
    (save-window-excursion
      (org-agenda-list nil (thesis-dashboard--today) 1)
      (let ((buf (get-buffer org-agenda-buffer-name)))
        (if (not buf)
            ""
          (with-current-buffer buf
            (buffer-substring (point-min) (point-max))))))))

(defun thesis-dashboard-open-full-agenda ()
  (interactive)
  (org-agenda-list))


;;; Pastel SVG pill buttons

(defun thesis-dashboard--svg-pill (label &optional tone width)
  "Return a compact pastel SVG pill for LABEL."
  (let* ((tone (or tone 'lavender))
         (palette
          '((sage . ("#E8F2E4" "#61745C" "#BFD5B8"))
            (rose . ("#F8E7EC" "#9A6D78" "#E4C6D0"))
            (blue . ("#E7EFF8" "#607A94" "#C4D5E8"))
            (lavender . ("#EFE7F7" "#776287" "#D7C6E7"))
            (gold . ("#FAF2DD" "#9A7A3C" "#E7D39A"))))
         (colors (or (cdr (assq tone palette))
                     (cdr (assq 'lavender palette))))
         (fill (nth 0 colors))
         (text-color (nth 1 colors))
         (stroke (nth 2 colors))
         (height thesis-dashboard-button-height)
         (width (or width
                    (max 90 (+ 26 (* 7 (string-width label))))))
         (svg (svg-create width height)))
    (svg-rectangle svg 1 1 (- width 2) (- height 2)
                   :rx (/ height 2)
                   :ry (/ height 2)
                   :fill fill
                   :stroke stroke
                   :stroke-width 1.2)
    (svg-text svg label
              :x (/ width 2)
              :y (+ (/ height 2) 4)
              :text-anchor "middle"
              :font-family "Iosevka, Fira Code, SF Mono, Menlo, monospace"
              :font-size thesis-dashboard-button-font-size
              :font-weight "500"
              :fill text-color)
    (svg-image svg :ascent 'center)))

(defun thesis-dashboard--insert-pill-button
    (label action &optional tone width help)
  "Insert a clickable pastel SVG pill."
  (let ((start (point)))
    (insert " ")
    (insert-text-button
     " "
     'follow-link t
     'action action
     'help-echo (or help label)
     'display (thesis-dashboard--svg-pill label tone width)
     'rear-nonsticky t)
    (insert " ")
    (add-text-properties start (point) '(cursor hand))))

(defun thesis-dashboard--insert-command-bar ()
  "Insert quick links for the main workspace resources."
  (thesis-dashboard--insert-section "⚡" "Quick Links")

  (thesis-dashboard--insert-pill-button
   "📓 Journal"
   (lambda (_) (thesis-dashboard-open-todays-journal))
   'lavender 96)

  (thesis-dashboard--insert-pill-button
   "📚 Literature Hub"
   (lambda (_) (thesis-dashboard-open-literature-hub))
   'blue 128)

  (thesis-dashboard--insert-pill-button
   "🧠 Architecture"
   (lambda (_) (thesis-dashboard-open-architecture))
   'sage 118)

  (thesis-dashboard--insert-pill-button
   "➕ Capture"
   (lambda (_) (call-interactively #'org-capture))
   'rose 96)

  (thesis-dashboard--insert-pill-button
   "↻ Refresh"
   (lambda (_) (thesis-dashboard-refresh-workspace))
   'gold 96)

  (insert "\n"))

;;; Utilities

;;; Utilities

(defun thesis-dashboard--today ()
  (format-time-string "%Y-%m-%d"))

(defun thesis-dashboard--parse-date (date)
  (date-to-time (concat date " 12:00")))

(defun thesis-dashboard--days-between (from to)
  (floor (/ (float-time
             (time-subtract
              (thesis-dashboard--parse-date to)
              (thesis-dashboard--parse-date from)))
            86400)))

(defun thesis-dashboard--days-remaining ()
  (max 0 (thesis-dashboard--days-between
          (thesis-dashboard--today)
          thesis-dashboard-submission-date)))

(defun thesis-dashboard--submission-label ()
  (format-time-string
   "%-d %B %Y"
   (thesis-dashboard--parse-date thesis-dashboard-submission-date)))

(defun thesis-dashboard--separator (&optional width)
  (concat (make-string (or width 58) ?─) "\n"))

(defun thesis-dashboard--insert-section (icon title)
  "Insert a dashboard section header and begin a pastel card."
  (unless (bobp)
    (insert "\n"))
  (let ((start (point)))
    (insert (format "%s  %s\n" icon title))
    (insert (propertize (make-string 58 ?─)
                        'face '(:foreground "#cfc5bd")))
    (insert "\n")
    (thesis-dashboard--record-card start (point) title)))

(defun thesis-dashboard--centered-line (text &optional face)
  (let* ((width (max 58 (window-body-width)))
         (padding (max 0 (/ (- width (string-width text)) 2))))
    (insert (make-string padding ?\s))
    (insert (if face (propertize text 'face face) text))
    (insert "\n")))

(defun thesis-dashboard--progress-bar (percent &optional cells)
  (let* ((cells (or cells 10))
         (clamped (max 0 (min 100 percent)))
         (filled (round (* cells (/ clamped 100.0))))
         (empty (- cells filled)))
    (if (= clamped 100)
        "✓"
      (concat (make-string filled ?▓)
              (make-string empty ?░)
              (format " %d%%" clamped)))))

(defun thesis-dashboard--duration (minutes)
  (format "%dh %02dm" (/ minutes 60) (% minutes 60)))

(defun thesis-dashboard--category-symbol (category)
  (or (cdr (assoc-string category thesis-dashboard-category-symbols t))
      "•"))

(defun thesis-dashboard--make-button (label marker &optional face)
  (insert-text-button
   label
   'follow-link t
   'face (or face 'link)
   'thesis-marker marker
   'action
   (lambda (button)
     (let ((m (button-get button 'thesis-marker)))
       (when (and (markerp m) (marker-buffer m))
         (pop-to-buffer (marker-buffer m))
         (goto-char m)
         (org-show-context)
         (org-show-entry))))))

(defun thesis-dashboard--marker-at-point ()
  (or (get-text-property (point) 'thesis-marker)
      (let ((button (button-at (point))))
        (and button (button-get button 'thesis-marker)))))

(defun thesis-dashboard-jump ()
  (interactive)
  (let ((agenda-marker
         (or (get-text-property (point) 'org-marker)
             (get-text-property (point) 'org-hd-marker)))
        (marker (thesis-dashboard--marker-at-point)))
    (cond
     ((and (markerp agenda-marker) (marker-buffer agenda-marker))
      (pop-to-buffer (marker-buffer agenda-marker))
      (goto-char agenda-marker)
      (org-show-context)
      (org-show-entry))
     ((and (markerp marker) (marker-buffer marker))
      (pop-to-buffer (marker-buffer marker))
      (goto-char marker)
      (org-show-context)
      (org-show-entry))
     ((button-at (point)) (push-button))
     (t (user-error "No dashboard item at point")))))

(defun thesis-dashboard-clock-in ()
  "Clock into the Org entry represented at point."
  (interactive)
  (let ((marker (thesis-dashboard--marker-at-point)))
    (if (and (markerp marker) (marker-buffer marker))
        (org-with-point-at marker
          (org-clock-in))
      (user-error "No Org task at point"))))

(defun thesis-dashboard-quit ()
  (interactive)
  (quit-window t))

;;; LaTeX word counting

(defun thesis-dashboard--expand-writing-files ()
  (let (files)
    (dolist (entry thesis-dashboard-writing-files)
      (let ((path (expand-file-name entry)))
        (cond
         ((and (file-regular-p path)
               (string-match-p "\\.tex\\'" path))
          (push path files))
         ((file-directory-p path)
          (setq files
                (nconc
                 (directory-files-recursively path "\\.tex\\'")
                 files))))))
    (delete-dups files)))

(defun thesis-dashboard--strip-document-boundaries ()
  (goto-char (point-min))
  (when (re-search-forward "\\\\begin{document}" nil t)
    (delete-region (point-min) (point)))
  (goto-char (point-min))
  (when (re-search-forward "\\\\end{document}" nil t)
    (delete-region (match-beginning 0) (point-max))))

(defun thesis-dashboard--strip-comments ()
  (goto-char (point-min))
  (while (re-search-forward "\\(^\\|[^\\\\]\\)%.*$" nil t)
    (replace-match (match-string 1) t t)))

(defun thesis-dashboard--strip-environment (name)
  (goto-char (point-min))
  (let ((re (format "\\\\begin{%s}\\(?:.\\|\n\\)*?\\\\end{%s}"
                    (regexp-quote name)
                    (regexp-quote name))))
    (while (re-search-forward re nil t)
      (replace-match " " t t))))

(defun thesis-dashboard--strip-latex ()
  (thesis-dashboard--strip-document-boundaries)
  (thesis-dashboard--strip-comments)

  (dolist (env '("equation" "equation*" "align" "align*" "alignat"
                 "alignat*" "gather" "gather*" "multline" "multline*"
                 "displaymath" "math" "figure" "figure*" "table" "table*"
                 "tabular" "tabular*" "tikzpicture" "lstlisting" "verbatim"
                 "Verbatim" "minted" "algorithm" "algorithmic"
                 "thebibliography"))
    (thesis-dashboard--strip-environment env))

  (dolist (re '("\\\\\\[\\(?:.\\|\n\\)*?\\\\\\]"
                "\\\\\\(\\(?:.\\|\n\\)*?\\\\\\)"
                "\\$\\$\\(?:.\\|\n\\)*?\\$\\$"
                "\\$[^$\n]*\\$"))
    (goto-char (point-min))
    (while (re-search-forward re nil t)
      (replace-match " " t t)))

  ;; Commands whose contents are not prose.
  (goto-char (point-min))
  (while
      (re-search-forward
       "\\\\\\(?:cite\\|citep\\|citet\\|parencite\\|textcite\\|autocite\\|footcite\\|nocite\\|ref\\|eqref\\|autoref\\|cref\\|Cref\\|pageref\\|label\\|index\\|gls\\|acrshort\\|acrlong\\|includegraphics\\|bibliography\\|addbibresource\\|input\\|include\\)\\*?\\(?:\\[[^]]*\\]\\)*{[^{}]*}"
       nil t)
    (replace-match " " t t))

  ;; Commands whose visible argument should be retained.
  (dotimes (_ 5)
    (goto-char (point-min))
    (while
        (re-search-forward
         "\\\\\\(?:chapter\\|part\\|section\\|subsection\\|subsubsection\\|paragraph\\|subparagraph\\|title\\|caption\\|textbf\\|textit\\|texttt\\|textrm\\|textsf\\|textsc\\|emph\\|underline\\|mbox\\|makebox\\|footnote\\)\\*?\\(?:\\[[^]]*\\]\\)*{\\([^{}]*\\)}"
         nil t)
      (replace-match "\\1" t nil)))

  (goto-char (point-min))
  (while (re-search-forward "\\\\[A-Za-z@]+\\*?\\(?:\\[[^]]*\\]\\)*" nil t)
    (replace-match " " t t))
  (goto-char (point-min))
  (while (re-search-forward "\\\\." nil t)
    (replace-match " " t t))
  (goto-char (point-min))
  (while (re-search-forward "[{}~&_^#]" nil t)
    (replace-match " " t t))
  (goto-char (point-min))
  (while (re-search-forward "[ \t\n\r]+" nil t)
    (replace-match " " t t)))

(defun thesis-dashboard--file-word-count (file)
  (condition-case nil
      (with-temp-buffer
        (insert-file-contents file)
        (thesis-dashboard--strip-latex)
        (count-words (point-min) (point-max)))
    (error 0)))

(defun thesis-dashboard--current-word-counts ()
  (mapcar (lambda (file)
            (cons file (thesis-dashboard--file-word-count file)))
          (thesis-dashboard--expand-writing-files)))

(defun thesis-dashboard--total-readable-words ()
  (apply #'+ 0 (mapcar #'cdr (thesis-dashboard--current-word-counts))))

(defun thesis-dashboard--read-state ()
  (when (file-exists-p thesis-dashboard-state-file)
    (condition-case nil
        (with-temp-buffer
          (insert-file-contents thesis-dashboard-state-file)
          (read (current-buffer)))
      (error nil))))

(defun thesis-dashboard--write-state (state)
  (make-directory (file-name-directory thesis-dashboard-state-file) t)
  (with-temp-file thesis-dashboard-state-file
    (let ((print-length nil)
          (print-level nil))
      (prin1 state (current-buffer)))))

(defun thesis-dashboard--update-word-history ()
  "Return plist with :total :today :week and update persisted history."
  (let* ((today (thesis-dashboard--today))
         (counts (thesis-dashboard--current-word-counts))
         (total (apply #'+ 0 (mapcar #'cdr counts)))
         (state (or (thesis-dashboard--read-state) '()))
         (day (assoc today (plist-get state :days)))
         (baseline (or (plist-get (cdr day) :baseline) counts))
         (delta 0))
    (dolist (pair counts)
      (let* ((file (car pair))
             (current (cdr pair))
             (start (or (cdr (assoc file baseline)) current)))
        (setq delta (+ delta (- current start)))))
    (setq delta (max 0 delta))
    (let* ((days (assq-delete-all today (plist-get state :days)))
           (entry (cons today (list :baseline baseline
                                   :latest counts
                                   :delta delta)))
           (new-days (cons entry days))
           (week-start
            (format-time-string
             "%Y-%m-%d"
             (time-subtract (current-time) (days-to-time 6))))
           (week-total 0))
      (dolist (d new-days)
        (when (and (string>= (car d) week-start)
                   (string<= (car d) today))
          (setq week-total
                (+ week-total (or (plist-get (cdr d) :delta) 0)))))
      (setq state (plist-put state :days new-days))
      (thesis-dashboard--write-state state)
      (list :total total :today delta :week week-total :days new-days))))

;;; Journal streak

(defun thesis-dashboard--journal-dates ()
  (let (dates)
    (when (file-exists-p thesis-dashboard-journal-file)
      (with-temp-buffer
        (insert-file-contents thesis-dashboard-journal-file)
        (goto-char (point-min))
        (while (re-search-forward
                "\\b\\([0-9]\\{4\\}-[0-9]\\{2\\}-[0-9]\\{2\\}\\)\\b"
                nil t)
          (push (match-string 1) dates))))
    (delete-dups dates)))

(defun thesis-dashboard--date-minus-days (date days)
  (format-time-string
   "%Y-%m-%d"
   (time-subtract (thesis-dashboard--parse-date date)
                  (days-to-time days))))

(defun thesis-dashboard--writing-streak ()
  (let* ((dates (thesis-dashboard--journal-dates))
         (today (thesis-dashboard--today))
         (cursor (if (member today dates)
                     today
                   (thesis-dashboard--date-minus-days today 1)))
         (streak 0))
    (while (member cursor dates)
      (setq streak (1+ streak)
            cursor (thesis-dashboard--date-minus-days cursor 1)))
    streak))

;;; Thesis plan and progress

(defun thesis-dashboard--chapter-heading-p ()
  (string-match-p
   "\\`\\(?:CHAPTER\\|Chapter\\)[[:space:]]+[0-9]+"
   (org-get-heading t t t t)))

(defun thesis-dashboard--chapter-progress ()
  (let (rows)
    (when (file-readable-p thesis-dashboard-plan-file)
      (with-current-buffer (find-file-noselect thesis-dashboard-plan-file)
        (org-with-wide-buffer
         (goto-char (point-min))
         (while (re-search-forward org-heading-regexp nil t)
           (when (and (= (org-current-level) 1)
                      (thesis-dashboard--chapter-heading-p))
             (let* ((marker (copy-marker (line-beginning-position)))
                    (title (org-get-heading t t t t))
                    (end (save-excursion (org-end-of-subtree t t)))
                    (total 0)
                    (done 0))
               (save-excursion
                 (forward-line 1)
                 (while (re-search-forward org-heading-regexp end t)
                   (let ((state (org-get-todo-state)))
                     (when state
                       (setq total (1+ total))
                       (when (member state org-done-keywords)
                         (setq done (1+ done)))))))
               (push (list :title title
                           :marker marker
                           :done done
                           :total total
                           :percent (if (> total 0)
                                        (round (* 100.0 (/ done (float total))))
                                      0))
                     rows)))))))
    (nreverse rows)))

(defun thesis-dashboard--thesis-summary ()
  (let* ((rows (thesis-dashboard--chapter-progress))
         (chapters-total (length rows))
         (chapters-done
          (cl-count-if (lambda (r) (= 100 (plist-get r :percent))) rows))
         (tasks-total (apply #'+ 0 (mapcar (lambda (r) (plist-get r :total)) rows)))
         (tasks-done (apply #'+ 0 (mapcar (lambda (r) (plist-get r :done)) rows))))
    (list :chapters-done chapters-done
          :chapters-total chapters-total
          :percent (if (> tasks-total 0)
                       (round (* 100.0 (/ tasks-done (float tasks-total))))
                     0))))

(defun thesis-dashboard--tagged-items (tag &optional limit)
  (let (items)
    (when (file-readable-p thesis-dashboard-plan-file)
      (with-current-buffer (find-file-noselect thesis-dashboard-plan-file)
        (org-with-wide-buffer
         (goto-char (point-min))
         (while (re-search-forward org-heading-regexp nil t)
           (let ((todo (org-get-todo-state)))
             (when (and todo
                        (not (member todo org-done-keywords))
                        (member tag (org-get-tags)))
               (push (list :title (org-get-heading t t t t)
                           :todo todo
                           :marker (copy-marker (line-beginning-position)))
                     items)))))))
    (setq items (nreverse items))
    (if limit
        (cl-subseq items 0 (min limit (length items)))
      items)))

(defun thesis-dashboard--explicit-deliverables ()
  (let (items)
    (when (file-readable-p thesis-dashboard-plan-file)
      (with-current-buffer (find-file-noselect thesis-dashboard-plan-file)
        (org-with-wide-buffer
         (goto-char (point-min))
         (when (re-search-forward
                "^\\*+ Today's Deliverable[ \t]*$" nil t)
           (let ((end (save-excursion (org-end-of-subtree t t))))
             (forward-line 1)
             (while (< (point) end)
               (when (looking-at "^[ \t]*[-+] \\(?:\\[[ X-]\\] \\)?\\(.*\\)$")
                 (push (string-trim (match-string 1)) items))
               (forward-line 1)))))))
    (nreverse items)))

;;; Agenda collection

(defun thesis-dashboard--timestamp-date (stamp)
  (when (and stamp
             (string-match
              "\\([0-9]\\{4\\}-[0-9]\\{2\\}-[0-9]\\{2\\}\\)"
              stamp))
    (match-string 1 stamp)))

(defun thesis-dashboard--timestamp-time (stamp)
  (when (and stamp
             (string-match "\\([0-9]\\{2\\}:[0-9]\\{2\\}\\)" stamp))
    (match-string 1 stamp)))

(defun thesis-dashboard--nearest-project-title ()
  (save-excursion
    (let ((title nil))
      (while (and (not title) (org-up-heading-safe))
        (let ((candidate (org-get-heading t t t t)))
          (when (or (= (org-current-level) 1)
                    (string-match-p
                     "\\`\\(?:CHAPTER\\|Chapter\\)[[:space:]]+[0-9]+"
                     candidate))
            (setq title candidate))))
      (or title (org-get-category)))))

(defun thesis-dashboard--collect-agenda ()
  (let* ((today (thesis-dashboard--today))
         (week-end
          (format-time-string "%Y-%m-%d"
                              (time-add (current-time) (days-to-time 7))))
         today-items overdue-items upcoming-items completed-items)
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
                    (active (or scheduled deadline))
                    (date (thesis-dashboard--timestamp-date active))
                    (closed-date (thesis-dashboard--timestamp-date closed))
                    (category (org-get-category))
                    (marker (copy-marker (line-beginning-position)))
                    (project (thesis-dashboard--nearest-project-title))
                    (entry (list :title title
                                 :todo todo
                                 :stamp active
                                 :scheduled scheduled
                                 :deadline deadline
                                 :date date
                                 :category category
                                 :project project
                                 :marker marker)))
               (cond
                ((and closed-date (string= closed-date today))
                 (push entry completed-items))
                ((and todo (member todo org-done-keywords)) nil)
                ((and date (string= date today))
                 (push entry today-items))
                ((and date (string< date today))
                 (push entry overdue-items))
                ((and date (string> date today) (string<= date week-end))
                 (push entry upcoming-items)))))))))
    (list :today (sort today-items
                       (lambda (a b)
                         (string< (or (thesis-dashboard--timestamp-time
                                      (plist-get a :stamp)) "99:99")
                                  (or (thesis-dashboard--timestamp-time
                                      (plist-get b :stamp)) "99:99"))))
          :overdue (nreverse overdue-items)
          :upcoming (sort upcoming-items
                          (lambda (a b)
                            (string< (plist-get a :date)
                                     (plist-get b :date))))
          :completed (nreverse completed-items))))

(defun thesis-dashboard--group-overdue (items)
  (let (groups)
    (dolist (item items)
      (let* ((project (or (plist-get item :project)
                          (plist-get item :category)
                          "Other"))
             (cell (assoc project groups)))
        (if cell
            (setcdr cell (cons item (cdr cell)))
          (push (cons project (list item)) groups))))
    (sort groups
          (lambda (a b) (> (length (cdr a)) (length (cdr b)))))))

(defun thesis-dashboard--smart-deliverables (agenda)
  (or (thesis-dashboard--journal-deliverables)
      (thesis-dashboard--explicit-deliverables)
      (let* ((today (plist-get agenda :today))
             (writing
              (cl-find-if
               (lambda (item)
                 (or (string-match-p
                      "writing\\|chapter\\|results\\|discussion"
                      (downcase (plist-get item :title)))
                     (string-match-p
                      "writing"
                      (downcase (or (plist-get item :category) "")))))
               today)))
        (when writing
          (list (plist-get writing :title))))))

;;; Clock integration

(defun thesis-dashboard--clock-active-p ()
  (and (boundp 'org-clock-current-task)
       org-clock-current-task
       (markerp org-clock-marker)
       (marker-buffer org-clock-marker)))

(defun thesis-dashboard--clock-elapsed-minutes ()
  (if (and (thesis-dashboard--clock-active-p)
           (boundp 'org-clock-start-time)
           org-clock-start-time)
      (floor (/ (float-time
                 (time-subtract (current-time) org-clock-start-time))
                60))
    0))

(defun thesis-dashboard--clock-minutes-in-range (start-date end-date)
  "Approximate clock minutes in Org agenda files between dates, inclusive."
  (let ((total 0))
    (dolist (file (org-agenda-files t))
      (when (file-readable-p file)
        (with-temp-buffer
          (insert-file-contents file)
          (goto-char (point-min))
          (while
              (re-search-forward
               "CLOCK: \\[\\([0-9]\\{4\\}-[0-9]\\{2\\}-[0-9]\\{2\\}\\)[^]]*\\]--\\[[^]]*\\] =>[ \t]+\\([0-9]+\\):\\([0-9][0-9]\\)"
               nil t)
            (let ((date (match-string 1))
                  (hours (string-to-number (match-string 2)))
                  (mins (string-to-number (match-string 3))))
              (when (and (string>= date start-date)
                         (string<= date end-date))
                (setq total (+ total (* hours 60) mins))))))))
    total))

(defun thesis-dashboard--clock-stats ()
  (let* ((today (thesis-dashboard--today))
         (week-start
          (format-time-string "%Y-%m-%d"
                              (time-subtract (current-time) (days-to-time 6))))
         (today-minutes (thesis-dashboard--clock-minutes-in-range today today))
         (week-minutes (thesis-dashboard--clock-minutes-in-range
                        week-start today)))
    (when (thesis-dashboard--clock-active-p)
      (let ((elapsed (thesis-dashboard--clock-elapsed-minutes)))
        (setq today-minutes (+ today-minutes elapsed)
              week-minutes (+ week-minutes elapsed))))
    (list :today today-minutes :week week-minutes)))


(defun thesis-dashboard-open-literature-hub ()
  "Open the literature review tracker."
  (interactive)
  (find-file (expand-file-name thesis-dashboard-literature-hub-file)))

(defun thesis-dashboard-open-architecture ()
  "Open the PhD architecture file.
This does not create or populate the file automatically."
  (interactive)
  (find-file (expand-file-name thesis-dashboard-architecture-file)))

(defun thesis-dashboard-refresh-workspace ()
  "Refresh the full thesis workspace when available."
  (interactive)
  (if (fboundp 'thesis-workspace-refresh)
      (thesis-workspace-refresh)
    (thesis-dashboard)))


(defun thesis-dashboard--life-category-p (category)
  "Return non-nil when CATEGORY is configured as a life category."
  (and category
       (cl-some
        (lambda (name)
          (string-equal (downcase category) (downcase name)))
        thesis-dashboard-life-categories)))

(defun thesis-dashboard--life-item-p (item)
  "Return non-nil when ITEM belongs to a life category."
  (thesis-dashboard--life-category-p (plist-get item :category)))

(defun thesis-dashboard--non-life-overdue-items (agenda)
  "Return overdue agenda items excluding life categories."
  (cl-remove-if #'thesis-dashboard--life-item-p
                (plist-get agenda :overdue)))

(defun thesis-dashboard--life-items (agenda)
  "Return overdue, today, and upcoming life items from AGENDA."
  (let ((overdue
         (mapcar
          (lambda (item)
            (plist-put (copy-sequence item) :dashboard-status 'overdue))
          (cl-remove-if-not
           #'thesis-dashboard--life-item-p
           (plist-get agenda :overdue))))
        (today
         (mapcar
          (lambda (item)
            (plist-put (copy-sequence item) :dashboard-status 'today))
          (cl-remove-if-not
           #'thesis-dashboard--life-item-p
           (plist-get agenda :today))))
        (upcoming
         (mapcar
          (lambda (item)
            (plist-put (copy-sequence item) :dashboard-status 'upcoming))
          (cl-remove-if-not
           #'thesis-dashboard--life-item-p
           (plist-get agenda :upcoming)))))
    (append overdue today upcoming)))

(defun thesis-dashboard--status-label (item)
  "Return a compact status label for ITEM."
  (pcase (plist-get item :dashboard-status)
    ('overdue "OVERDUE")
    ('today "TODAY")
    ('upcoming (or (plist-get item :date) "UPCOMING"))
    (_ "")))


(defun thesis-dashboard--scheduled-today-items (agenda)
  "Return entries explicitly SCHEDULED for today.
Deadlines without a SCHEDULED timestamp are excluded."
  (let ((today (thesis-dashboard--today)))
    (cl-remove-if-not
     (lambda (item)
       (let ((scheduled (plist-get item :scheduled)))
         (and scheduled
              (string=
               (or (thesis-dashboard--timestamp-date scheduled) "")
               today))))
     (plist-get agenda :today))))

;;; Rendering helpers

(defun thesis-dashboard--insert-agenda-entry (item &optional include-date)
  (let* ((time (or (thesis-dashboard--timestamp-time
                    (plist-get item :stamp)) ""))
         (date (plist-get item :date))
         (cat (or (plist-get item :category) ""))
         (symbol (thesis-dashboard--category-symbol cat))
         (prefix (if include-date
                     (format "%s %-5s" date time)
                   (format "%-5s" time))))
    (insert (format "  %-16s %s  " prefix symbol))
    (thesis-dashboard--make-button
     (plist-get item :title)
     (plist-get item :marker))
    (insert "\n")))


(defun thesis-dashboard--insert-workspace-shortcuts ()
  "Insert the compact workspace shortcut reference."
  (thesis-dashboard--insert-section "⌨" "Workspace Shortcuts")
  (insert "  TAB      Next pane             S-TAB    Previous pane\n")
  (insert "  RET      Open selected item    c        Clock into task\n")
  (insert "  g        Refresh workspace     j        Today's journal\n")
  (insert "  l        Literature Hub        a        PhD Architecture\n")
  (insert "  q        Quit workspace\n"))

(defun thesis-dashboard--insert-workspace-guide ()
  "Insert instructions for using the workspace."
  (thesis-dashboard--insert-section "🧭" "How to Use This Workspace")
  (insert "  1. Review Today's Deliverable.\n")
  (insert "  2. Choose one task and clock into it.\n")
  (insert "  3. Work until the end of the planned block.\n")
  (insert "  4. Capture new ideas instead of switching tasks.\n")
  (insert "  5. Leave TODOs for gaps and keep moving.\n")
  (insert "  6. Review Architecture every Friday.\n"))

(defun thesis-dashboard--insert-focus-rules ()
  "Insert the dashboard's focus rules."
  (thesis-dashboard--insert-section "🎯" "Focus Rules")
  (insert "  • One deliverable at a time.\n")
  (insert "  • Stay in the current pane.\n")
  (insert "  • Capture distractions instead of following them.\n")
  (insert "  • Do not redesign the system during a writing block.\n")
  (insert "  • Finished beats perfect.\n"))

(defun thesis-dashboard--friday-p ()
  "Return non-nil on Friday."
  (= (string-to-number (format-time-string "%u")) 5))

(defun thesis-dashboard--insert-architecture-review ()
  "Insert the Friday Architecture Review card on Fridays."
  (when (thesis-dashboard--friday-p)
    (thesis-dashboard--insert-section
     "🧠" "Friday Architecture Review")
    (insert "  □ Review the Parking Lot.\n")
    (insert "  □ Promote useful ideas into the thesis roadmap.\n")
    (insert "  □ Remove stale or distracting ideas.\n")
    (insert "  □ Update next week's priorities.\n")
    (insert "  □ Record important decisions.\n")
    (insert "\n")
    (thesis-dashboard--insert-pill-button
     "🧠 Open Architecture"
     (lambda (_) (thesis-dashboard-open-architecture))
     'lavender
     174)
    (insert "\n")))

(defun thesis-dashboard--insert-current-focus ()
  (thesis-dashboard--insert-section "🟢" "Current Focus")
  (if (thesis-dashboard--clock-active-p)
      (let ((elapsed (thesis-dashboard--clock-elapsed-minutes)))
        (insert (propertize "CLOCKED IN\n" 'face 'thesis-dashboard-active-face))
        (insert "  ")
        (thesis-dashboard--make-button
         org-clock-current-task
         org-clock-marker
         'thesis-dashboard-active-face)
        (insert "\n")
        (insert (format "  Started   %s\n"
                        (format-time-string "%H:%M" org-clock-start-time)))
        (insert (format "  Elapsed   %s\n"
                        (thesis-dashboard--duration elapsed))))
    (insert (propertize "⚪  No active Org Clock\n"
                        'face 'thesis-dashboard-muted-face)))
  (insert "\n"))

(defun thesis-dashboard--insert-deliverables (agenda)
  "Insert today's chosen deliverable."
  (thesis-dashboard--insert-section "🎯" "Today's Deliverable")
  (let ((items (thesis-dashboard--smart-deliverables agenda)))
    (if items
        (dolist (item items)
          (insert (format "  □ %s\n" item)))
      (insert
       (propertize
        "  No deliverable found for today.\n"
        'face 'thesis-dashboard-muted-face))))
  (insert "\n")
  (thesis-dashboard--insert-pill-button
   "📓 Open today's journal"
   (lambda (_) (thesis-dashboard-open-todays-journal))
   'lavender 170)
  (insert "\n"))


(defun thesis-dashboard--insert-today-scheduled (agenda)
  "Insert only tasks explicitly scheduled for today."
  (thesis-dashboard--insert-section "📅" "Today")
  (let ((items (thesis-dashboard--scheduled-today-items agenda)))
    (if items
        (dolist (item items)
          (thesis-dashboard--insert-agenda-entry item))
      (insert
       (propertize
        "  Nothing explicitly scheduled today.\n"
        'face 'thesis-dashboard-muted-face))))
  (insert "\n"))

(defun thesis-dashboard--insert-agenda (agenda)
  "Insert scheduled-today and upcoming task sections."
  (thesis-dashboard--insert-today-scheduled agenda)

  (thesis-dashboard--insert-section "🛰" "Upcoming")
  (let ((items (plist-get agenda :upcoming)))
    (if items
        (dolist (item
                 (cl-subseq
                  items
                  0
                  (min thesis-dashboard-upcoming-display-limit
                       (length items))))
          (thesis-dashboard--insert-agenda-entry item t))
      (insert
       (propertize "  None\n"
                   'face 'thesis-dashboard-muted-face))))
  (insert "\n"))

(defun thesis-dashboard--insert-needs-attention (agenda)
  "Insert overdue non-life tasks."
  (thesis-dashboard--insert-section "🚨" "Needs Attention")
  (let* ((items (thesis-dashboard--non-life-overdue-items agenda))
         (shown
          (cl-subseq items
                     0
                     (min thesis-dashboard-needs-attention-limit
                          (length items)))))
    (if shown
        (dolist (item shown)
          (insert "  ")
          (insert
           (propertize
            (format "%-10s" (or (plist-get item :category) "Other"))
            'face 'thesis-dashboard-warning-face))
          (insert " ")
          (thesis-dashboard--make-button
           (plist-get item :title)
           (plist-get item :marker))
          (insert "\n"))
      (insert
       (propertize
        "  Nothing overdue outside Life.\n"
        'face 'thesis-dashboard-muted-face)))
    (when (> (length items) thesis-dashboard-needs-attention-limit)
      (insert
       (propertize
        (format "  +%d more in Org Agenda\n"
                (- (length items)
                   thesis-dashboard-needs-attention-limit))
        'face 'thesis-dashboard-muted-face)))))

(defun thesis-dashboard--insert-life (agenda)
  "Insert overdue, today, and upcoming Life tasks."
  (thesis-dashboard--insert-section "🏡" "Life")
  (let* ((items (thesis-dashboard--life-items agenda))
         (shown
          (cl-subseq items
                     0
                     (min thesis-dashboard-life-display-limit
                          (length items)))))
    (if shown
        (dolist (item shown)
          (insert "  ")
          (insert
           (propertize
            (format "%-12s" (thesis-dashboard--status-label item))
            'face
            (if (eq (plist-get item :dashboard-status) 'overdue)
                'thesis-dashboard-warning-face
              'thesis-dashboard-muted-face)))
          (insert " ")
          (thesis-dashboard--make-button
           (plist-get item :title)
           (plist-get item :marker))
          (insert "\n"))
      (insert
       (propertize
        "  No current Life tasks.\n"
        'face 'thesis-dashboard-muted-face)))
    (when (> (length items) thesis-dashboard-life-display-limit)
      (insert
       (propertize
        (format "  +%d more in Org Agenda\n"
                (- (length items)
                   thesis-dashboard-life-display-limit))
        'face 'thesis-dashboard-muted-face)))))

(defun thesis-dashboard--insert-literature ()
  (thesis-dashboard--insert-section "📖" "Literature Queue")
  (let ((items (thesis-dashboard--tagged-items "literature" 6)))
    (if items
        (dolist (item items)
          (insert (format "  %-7s " (plist-get item :todo)))
          (thesis-dashboard--make-button
           (plist-get item :title)
           (plist-get item :marker))
          (insert "\n"))
      (insert (propertize "  No open :literature: tasks.\n"
                          'face 'thesis-dashboard-muted-face))))
  (insert "\n"))

(defun thesis-dashboard--insert-progress ()
  (thesis-dashboard--insert-section "✍" "Current Writing")
  (let ((rows (thesis-dashboard--chapter-progress)))
    (if rows
        (dolist (row rows)
          (let* ((title (plist-get row :title))
                 (percent (plist-get row :percent))
                 (file (thesis-dashboard--chapter-file title)))
            (insert "  ")
            (thesis-dashboard--insert-chapter-file-link
             (format "%-38s" title)
             file)
            (insert "  ")
            (insert
             (propertize
              (thesis-dashboard--progress-bar percent)
              'face 'thesis-dashboard-progress-face))
            (when file
              (insert "  ")
              (let ((chapter-file file))
                (thesis-dashboard--insert-pill-button
                 "Open →"
                 (lambda (_button)
                   (find-file chapter-file))
                 'sage 78
                 chapter-file)))
            (insert "\n")))
      (insert (propertize "  No chapter headings found.\n"
                          'face 'thesis-dashboard-muted-face))))
  (insert "\n"))

(defun thesis-dashboard--insert-writing-bars (word-state)
  (insert (propertize "THIS WEEK · WORDS ADDED\n"
                      'face 'font-lock-keyword-face))
  (let* ((days (plist-get word-state :days))
         (today (thesis-dashboard--today))
         (max-value 1)
         rows)
    (dotimes (offset 7)
      (let* ((date (thesis-dashboard--date-minus-days today (- 6 offset)))
             (value (or (plist-get (cdr (assoc date days)) :delta) 0)))
        (setq max-value (max max-value value))
        (push (cons date value) rows)))
    (dolist (row (nreverse rows))
      (let* ((date (car row))
             (value (cdr row))
             (label (format-time-string "%a" (thesis-dashboard--parse-date date)))
             (cells (if (= value 0) 0
                      (max 1 (round (* 16 (/ value (float max-value))))))))
        (insert (format "  %-3s  %s %d\n"
                        label
                        (make-string cells ?█)
                        value)))))
  (insert "\n"))

(defun thesis-dashboard--insert-stats (word-state)
  (thesis-dashboard--insert-section "📊" "Thesis Stats")
  (let* ((summary (thesis-dashboard--thesis-summary))
         (clocks (thesis-dashboard--clock-stats)))
    (insert (format "  %-25s %s\n"
                    "Readable thesis words"
                    (plist-get word-state :total)))
    (insert (format "  %-25s %s\n"
                    "Words written today"
                    (plist-get word-state :today)))
    (insert (format "  %-25s %s\n"
                    "Words written this week"
                    (plist-get word-state :week)))
    (insert (format "  %-25s %d days\n"
                    "Writing streak"
                    (thesis-dashboard--writing-streak)))
    (insert (format "  %-25s %s\n"
                    "Clocked today"
                    (thesis-dashboard--duration (plist-get clocks :today))))
    (insert (format "  %-25s %s\n"
                    "Clocked this week"
                    (thesis-dashboard--duration (plist-get clocks :week))))
    (insert (format "  %-25s %d/%d\n"
                    "Chapters completed"
                    (plist-get summary :chapters-done)
                    (plist-get summary :chapters-total)))
    (insert (format "  %-25s %s\n"
                    "Thesis complete"
                    (thesis-dashboard--progress-bar
                     (plist-get summary :percent)))))
  (insert "\n")
  (thesis-dashboard--insert-writing-bars word-state))

(defun thesis-dashboard--insert-parking-lot ()
  (thesis-dashboard--insert-section "🧠" "Architecture Parking Lot")
  (let ((items (thesis-dashboard--tagged-items "architecture" 6)))
    (if items
        (dolist (item items)
          (insert "  • ")
          (thesis-dashboard--make-button
           (plist-get item :title)
           (plist-get item :marker))
          (insert "\n"))
      (insert (propertize "  No open :architecture: tasks.\n"
                          'face 'thesis-dashboard-muted-face))))
  (insert "\n"))

(defun thesis-dashboard--insert-footer ()
  (thesis-dashboard--insert-scandi-divider)
  (insert (propertize
           "RET open · c clock · g refresh · j journal · l literature · a architecture · q close"
           'face 'thesis-dashboard-muted-face))
  (insert "\n"))

;;; Dashboard modes

(defvar thesis-dashboard-mode-map
  (let ((map (make-sparse-keymap)))
    (set-keymap-parent map special-mode-map)
    (define-key map (kbd "RET") #'thesis-dashboard-jump)
    (define-key map (kbd "c") #'thesis-dashboard-clock-in)
    (define-key map (kbd "g") #'thesis-dashboard-refresh-workspace)
    (define-key map (kbd "j") #'thesis-dashboard-open-todays-journal)
    (define-key map (kbd "l") #'thesis-dashboard-open-literature-hub)
    (define-key map (kbd "a") #'thesis-dashboard-open-architecture)
    (define-key map (kbd "f") #'thesis-dashboard-focus-mode)
    (define-key map (kbd "q") #'thesis-dashboard-quit)
    map))

(define-derived-mode thesis-dashboard-mode special-mode "Thesis-Dashboard"
  "Major mode for the thesis dashboard."
  (setq-local truncate-lines nil)
  (setq-local fill-column thesis-dashboard-card-width)
  (thesis-dashboard--apply-scandi-faces)
  (face-remap-add-relative
   'default :background "#f2ebe1" :foreground "#3e403b")
  (setq-local cursor-type nil)
  (setq-local mode-line-format nil)
  (setq-local header-line-format
              '(:eval
                (let* ((left "  THESIS OS")
                       (right
                        (format "Submission %s · %d days  "
                                (thesis-dashboard--submission-label)
                                (thesis-dashboard--days-remaining))))
                  (concat
                   (propertize left 'face '(:weight light))
                   (propertize " "
                               'display
                               `(space :align-to
                                       (- right ,(+ 2 (length right)))))
                   (propertize right
                               'face '(:weight light :height 0.9)))))))

(defun thesis-dashboard ()
  "Open or refresh the thesis dashboard."
  (interactive)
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
        (when (bound-and-true-p olivetti-mode)
          (olivetti-mode -1))
        (thesis-dashboard--apply-scandi-faces)
        (insert "\n")
        (thesis-dashboard--insert-scandi-header)
        (insert "\n")
        (thesis-dashboard--insert-workspace-shortcuts)
        (thesis-dashboard--insert-workspace-guide)
        (thesis-dashboard--insert-focus-rules)
        (thesis-dashboard--insert-architecture-review)
        (thesis-dashboard--insert-current-focus)
        (thesis-dashboard--insert-deliverables agenda)
        (thesis-dashboard--insert-today-scheduled agenda)
        (thesis-dashboard--insert-needs-attention agenda)
        (thesis-dashboard--insert-life agenda)
        (thesis-dashboard--insert-literature)
        (thesis-dashboard--insert-progress)
        (thesis-dashboard--insert-stats word-state)
        (thesis-dashboard--insert-parking-lot)
        (thesis-dashboard--insert-command-bar)
        (thesis-dashboard--insert-footer)
        (thesis-dashboard--apply-cards)
        (goto-char (point-min))))
    (pop-to-buffer buffer)))

;;; Focus mode

(defvar thesis-dashboard-focus-mode-map
  (let ((map (make-sparse-keymap)))
    (set-keymap-parent map special-mode-map)
    (define-key map (kbd "g") #'thesis-dashboard-focus-mode)
    (define-key map (kbd "RET") #'thesis-dashboard-jump)
    (define-key map (kbd "c") #'thesis-dashboard-clock-in)
    (define-key map (kbd "d") #'thesis-dashboard)
    (define-key map (kbd "q") #'thesis-dashboard-quit)
    map))

(define-derived-mode thesis-dashboard-focus-view-mode
  special-mode "Thesis-Focus"
  "Minimal focus view."
  (setq-local mode-line-format nil)
  (setq-local cursor-type nil)
  (setq-local header-line-format
              '(:eval
                (format "  FOCUS MODE · %s"
                        (format-time-string "%A %H:%M")))))

(defun thesis-dashboard-focus-mode ()
  "Open a minimal current-task focus view."
  (interactive)
  (let ((buffer (get-buffer-create thesis-dashboard-focus-buffer-name)))
    (with-current-buffer buffer
      (let ((inhibit-read-only t))
        (erase-buffer)
        (thesis-dashboard-focus-view-mode)
        (when (bound-and-true-p olivetti-mode)
          (olivetti-mode -1))
        (insert "\n\n")
        (thesis-dashboard--centered-line
         "FOCUS"
         'thesis-dashboard-title-face)
        (insert "\n")
        (if (thesis-dashboard--clock-active-p)
            (progn
              (thesis-dashboard--centered-line
               org-clock-current-task
               'thesis-dashboard-active-face)
              (thesis-dashboard--centered-line
               (format "Elapsed: %s"
                       (thesis-dashboard--duration
                        (thesis-dashboard--clock-elapsed-minutes)))
               'thesis-dashboard-subtitle-face)
              (insert "\n")
              (thesis-dashboard--centered-line
               "RET opens task · d returns to dashboard · q closes"
               'thesis-dashboard-muted-face)
              (add-text-properties
               (point-min) (point-max)
               (list 'thesis-marker org-clock-marker)))
          (thesis-dashboard--centered-line
           "No active Org Clock"
           'thesis-dashboard-muted-face)
          (insert "\n")
          (thesis-dashboard--centered-line
           "Return to the dashboard, select a task, and press c."
           'thesis-dashboard-subtitle-face))
        (goto-char (point-min))))
    (pop-to-buffer buffer)))

(provide 'thesis-dashboard)
;;; thesis-dashboard.el ends here
