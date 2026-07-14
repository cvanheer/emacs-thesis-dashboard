CHRISTINA'S THESIS DASHBOARD — VERSION 0.8
===========================================

FEATURES
--------
- Submission countdown to 13 October 2026
- Current Org Clock task and elapsed time
- Smart today's deliverable
- Mini agenda with visible times
- Overdue items compressed by project/chapter
- Upcoming items for the next seven days
- Literature and architecture queues from thesis-plan tags
- Automatic chapter progress from TODO states
- LaTeX-aware readable word count
- Words added today and this week
- Seven-day writing bars
- Journal-based writing streak
- Org Clock time today and this week
- Focus mode
- Clickable/keyboard navigation

INSTALL
-------
1. Copy thesis-dashboard.el to:

   ~/.config/doom/packages/thesis-dashboard/thesis-dashboard.el

2. Remove older thesis-dashboard loading blocks from setup_org_agenda.el or
   config.el. Keep only one loader.

3. Paste config-snippet.el into config.el or setup_org_agenda.el.

4. Reload Doom:

   M-x doom/reload

   A full restart is preferable after replacing the package file.

KEYS
----
SPC t d    Open dashboard
SPC t f    Open focus mode

Inside dashboard:
RET        Open selected task/chapter
c          Clock into selected task
g          Refresh
f          Focus mode
q          Close

Inside focus mode:
d          Return to dashboard
RET        Open active clock task
g          Refresh
q          Close

ORG PLAN CONVENTIONS
--------------------
For explicit daily deliverables:

* Today's Deliverable
- [ ] Finish Results 4.2
- [ ] Leave the first sentence of the next section

For queues:

** TODO Read relevant paper                                      :literature:
** TODO Reconsider Discussion ordering                         :architecture:

For chapter progress, use top-level headings beginning with Chapter/CHAPTER and
TODO states below them:

* CHAPTER 1: Introduction
** DONE 1.1 ...
** TODO 1.2 ...

WORD COUNTS
-----------
Only .tex files in thesis-dashboard-writing-files are counted.

The counter:
- ignores content before \begin{document} and after \end{document}
- counts a full chapter file when it has no document markers
- removes comments, maths, citations, references, labels, figures, tables,
  algorithms, listings, TikZ, bibliography environments, and LaTeX markup
- retains visible heading, caption, emphasis, and footnote text

Words today are net readable-word growth from the first dashboard refresh of
the day. The baseline/history is stored in:

~/.config/doom/.thesis-dashboard-state.el

To reset today's baseline, delete that file and reopen the dashboard.

CLOCKING
--------
The current task comes from Org Clock. Historical clock totals are read from
closed CLOCK lines in files listed in org-agenda-files. Active elapsed time is
added to today's and this week's totals.
