;;; +org.el -*- lexical-binding: t; -*-
;;; Second-brain configuration: org-roam, dailies, capture, agenda.
;;; Loaded from config.el via (load! "+org").

;; ── Norsk kalender ──────────────────────────────────────────────
;; Set norske dags- og månadsnamn manuelt, så vi ikkje er avhengige
;; av at OS-locale (nb_NO.UTF-8) er installert (spesielt på WSL).
(defvar my/norske-dagar
  ["søndag" "måndag" "tysdag" "onsdag" "torsdag" "fredag" "laurdag"]
  "Norsk dagsnamn, indeksert frå søndag (0).")

(defun my/norske-dag-namn ()
  "Returner dagens namn på norsk, med stor forbokstav.
Brukes i org-capture-malar via %()."
  (capitalize
   (aref my/norske-dagar
         (string-to-number (format-time-string "%w")))))

(setq calendar-day-name-array
      ["Søndag" "Måndag" "Tysdag" "Onsdag" "Torsdag" "Fredag" "Laurdag"]
      calendar-month-name-array
      ["Januar" "Februar" "Mars" "April" "Mai" "Juni"
       "Juli" "August" "September" "Oktober" "November" "Desember"])

;; ── Agenda & files ──────────────────────────────────────────────
(setq org-directory "~/org/"
      org-agenda-files (list "~/org/innboks.org"
                             "~/org/jobb.org"
                             "~/org/personleg.org"
                             "~/org/kalender.org")
      org-refile-targets '((org-agenda-files :maxlevel . 3))
      org-log-done 'time
      org-agenda-start-on-weekday 1)

(after! org
  (setq org-todo-keywords
        '((sequence "TODO(t)" "NEXT(n)" "WAIT(w@)" "|" "DONE(d)" "KILL(k)"))))

;; ── Capture templates ───────────────────────────────────────────
(after! org
  (setq org-capture-templates
        '(("t" "Task → inbox" entry (file "innboks.org")
           "* TODO %?\n%U\n%i")
          ("w" "Work task" entry (file+headline "jobb.org" "Oppgåver")
           "* TODO %?\n%U")
          ("p" "Private task" entry (file+headline "personleg.org" "Oppgåver")
           "* TODO %?\n%U")
          ("m" "Meeting" entry (file "innboks.org")
           "* Møte: %? :møte:\n%U"))))

;; ── Org-roam ────────────────────────────────────────────────────
(after! org-roam
  (setq org-roam-capture-templates
        '(("d" "default" plain "%?"
           :target (file+head "personleg/%<%Y%m%d%H%M%S>-${slug}.org"
                              "#+title: ${title}\n#+filetags: :personleg:\n")
           :unnarrowed t)

          ("w" "work note" plain "%?"
           :target (file+head "jobb/%<%Y%m%d%H%M%S>-${slug}.org"
                             "#+title: ${title}\n#+filetags: :jobb:\n")
           :unnarrowed t)

          ("c" "contact" plain
           "- Works at: %?\n- Context: \n"
           :target (file+head "kontakter/${slug}.org"
                              ":PROPERTIES:\n:EPOST:\n:TEL:\n:BURSDAG:\n:END:\n#+title: ${title}\n#+filetags: :kontakt:\n")
           :unnarrowed t)

          ("o" "organisation" plain
           "- What: %?\n- People: \n"
           :target (file+head "organisasjonar/${slug}.org"
                              "#+title: ${title}\n#+filetags: :organisasjon:\n")
           :unnarrowed t)

          ("p" "project" plain
           "* Mål\n%?\n* Oppgåver\n* Notat\n"
           :target (file+head "prosjekt/${slug}.org"
                              "#+title: ${title}\n#+filetags: :prosjekt:\n")
           :unnarrowed t)

          ("h" "homelab" plain "%?"
           :target (file+head "heimelab/${slug}.org"
                              "#+title: ${title}\n#+filetags: :heimelab:personleg:\n")
           :unnarrowed t)

          ("b" "hobby" plain "%?"
           :target (file+head "hobbiar/${slug}.org"
                              "#+title: ${title}\n#+filetags: :hobby:personleg:\n")
           :unnarrowed t)))

  ;; ── Dailies: tasks, groceries, hour schedule ──────────────────
  (setq org-roam-dailies-directory "dagleg/"
        org-roam-dailies-capture-templates
        `(("d" "default" entry "* %?"
           :target (file+head "%<%Y-%m-%d>.org"
                              ,(concat
                                "#+title: %<%Y-%m-%d> %(my/norske-dag-namn)\n\n"
                                "* Dagsmål\n\n"
                                "* Handleliste\n- [ ] \n\n"
                                "* Dagsplan\n"
                                "| Time  | Plan |\n|-------+-------|\n"
                                (mapconcat (lambda (h)
                                              (format "| %02d:00 |       |" h))
                                            (number-sequence 7 23) "\n")
                                "\n\n* Notat\n"))))))

;; ── Agenda views: work / private split ───────────────────────────
(after! org-agenda
  (setq org-agenda-custom-commands
        '(("w" "Work"
           ((agenda "" ((org-agenda-span 'day)))
            (tags-todo "jobb")))

          ("p" "Private"
           ((agenda "" ((org-agenda-span 'day)))
            (tags-todo "personleg|heimelab"))))))
