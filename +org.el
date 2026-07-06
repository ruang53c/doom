;;; +org.el -*- lexical-binding: t; -*-
;;; Second-brain configuration: org-roam, dailies, capture, agenda.
;;; Loaded from config.el via (load! "+org").

;; ── Agenda & files ──────────────────────────────────────────────
(setq org-directory "~/org/"
      org-agenda-files (list "~/org/inbox.org"
                             "~/org/work.org"
                             "~/org/private.org"
                             "~/org/calendar.org")
      org-refile-targets '((org-agenda-files :maxlevel . 3))
      org-log-done 'time
      org-agenda-start-on-weekday 1)

(after! org
  (setq org-todo-keywords
        '((sequence "TODO(t)" "NEXT(n)" "WAIT(w@)" "|" "DONE(d)" "KILL(k)"))))

;; ── Capture templates ───────────────────────────────────────────
(after! org
  (setq org-capture-templates
        '(("t" "Task → inbox" entry (file "inbox.org")
           "* TODO %?\n%U\n%i")
          ("w" "Work task" entry (file+headline "work.org" "Tasks")
           "* TODO %?\n%U")
          ("p" "Private task" entry (file+headline "private.org" "Tasks")
           "* TODO %?\n%U")
          ("m" "Meeting" entry (file "inbox.org")
           "* Meeting: %? :meeting:\n%U"))))

;; ── Org-roam ────────────────────────────────────────────────────
(after! org-roam
  (setq org-roam-capture-templates
        '(("d" "default" plain "%?"
           :target (file+head "private/%<%Y%m%d%H%M%S>-${slug}.org"
                              "#+title: ${title}\n#+filetags: :private:\n")
           :unnarrowed t)

          ("w" "work note" plain "%?"
           :target (file+head "work/%<%Y%m%d%H%M%S>-${slug}.org"
                             "#+title: ${title}\n#+filetags: :work:\n")
           :unnarrowed t)

          ("c" "contact" plain
           "- Works at: %?\n- Context: \n"
           :target (file+head "contacts/${slug}.org"
                              ":PROPERTIES:\n:EMAIL:\n:PHONE:\n:BIRTHDAY:\n:END:\n#+title: ${title}\n#+filetags: :contact:\n")
           :unnarrowed t)

          ("o" "organisation" plain
           "- What: %?\n- People: \n"
           :target (file+head "orgs/${slug}.org"
                              "#+title: ${title}\n#+filetags: :organisation:\n")
           :unnarrowed t)

          ("p" "project" plain
           "* Goal\n%?\n* Tasks\n* Notes\n"
           :target (file+head "projects/${slug}.org"
                              "#+title: ${title}\n#+filetags: :project:\n")
           :unnarrowed t)

          ("h" "homelab" plain "%?"
           :target (file+head "homelab/${slug}.org"
                              "#+title: ${title}\n#+filetags: :homelab:private:\n")
           :unnarrowed t)

          ("b" "hobby" plain "%?"
           :target (file+head "hobbies/${slug}.org"
                              "#+title: ${title}\n#+filetags: :hobby:private:\n")
           :unnarrowed t)))

  ;; ── Dailies: tasks, groceries, hour schedule ──────────────────
  (setq org-roam-dailies-directory "daily/"
        org-roam-dailies-capture-templates
        `(("d" "default" entry "* %?"
           :target (file+head "%<%Y-%m-%d>.org"
                              ,(concat
                                "#+title: %<%Y-%m-%d %A>\n\n"
                                "* Tasks today\n\n"
                                "* Groceries\n- [ ] \n\n"
                                "* Schedule\n"
                                "| Time  | Event |\n|-------+-------|\n"
                                ,(mapconcat (lambda (h)
                                              (format "| %02d:00 |       |" h))
                                            (number-sequence 7 23) "\n")
                                "\n\n* Notes\n"))))))

;; ── Agenda views: work / private split ───────────────────────────
(after! org-agenda
  (setq org-agenda-custom-commands
        '(("w" "Work"
           ((agenda "" ((org-agenda-span 'day)))
            (tags-todo "work")))

          ("p" "Private"
           ((agenda "" ((org-agenda-span 'day)))
            (tags-todo "private|homelab"))))))
