;;; +org.el -*- lexical-binding: t; -*-
;;; Second-brain configuration: org-roam, dailies, capture, agenda.
;;; Loaded from config.el via (load! "+org").

;; ── Norsk kalender ──────────────────────────────────────────────
(defvar my/norske-dagar
  ["søndag" "måndag" "tysdag" "onsdag" "torsdag" "fredag" "laurdag"]
  "Norsk dagsnamn, indeksert frå søndag (0).")

(defun my/norske-dag-namn ()
  "Returner dagens namn på norsk, med stor forbokstav."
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
      org-log-done 'time
      org-agenda-start-on-weekday 1)

;; ── Refile: send single roam TODOs into the agenda files ─────────
;; Roam blir referanse; einskild-oppgåver kan refilast (SPC m r) til
;; ei fil agenda ser på. Både overskrifter (maxlevel 3) OG sjølve fila
;; er gyldige mål, so du kan refile til toppen av personleg.org sjølv
;; om ho ikkje har ei "Oppgåver"-overskrift enno.
(setq org-refile-targets
      '(("~/org/personleg.org" :maxlevel . 3)
        ("~/org/jobb.org"      :maxlevel . 3)
        ("~/org/innboks.org"   :maxlevel . 3))
      org-refile-use-outline-path 'file      ; vis fil-namn i mål-stien
      org-outline-path-complete-in-steps nil ; fullfør heile stien på ein gong
      org-refile-allow-creating-parent-nodes 'confirm) ; lag ny overskrift ved behov

(after! org
  (setq org-todo-keywords
        '((sequence "TODO(t)" "NEXT(n)" "WAIT(w@)" "|" "DONE(d)" "KILL(k)"))))

;; ── Capture templates ───────────────────────────────────────────
(after! org
  (setq org-capture-templates
        '(("t" "Task -> inbox" entry (file "innboks.org")
           "* TODO %?\n%U\n%i")
          ("w" "Work task" entry (file+headline "jobb.org" "Oppgåver")
           "* TODO %?\n%U")
          ("p" "Private task" entry (file+headline "personleg.org" "Oppgåver")
           "* TODO %?\n%U")
          ("m" "Møte" entry (file "innboks.org")
           "* Møte: %? :møte:\n%U\n- Deltakarar: \n"))))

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

          ;; ── People: one namespace, subtype + role + domain ──────
          ("f" "folk (person)" plain
           "%?"
           :target (file+head
                    "folk/%<%Y%m%d%H%M%S>-${slug}.org"
                    ,(concat
                      ":PROPERTIES:\n:EPOST:\n:TLF:\n:BURSDAG:\n:END:\n"
                      "#+title: ${title}\n"
                      "#+filetags: :folk:%^{Type|personleg|jobb|offentleg}:"
                      "%^{Relasjon|kollega|ven|familie|mentor|forfattar|speldesignar|musikar|kjenning}:"
                      "%^{Domene|tryggleik|spel|skriving|musikk|fotball|anna}:\n\n"
                      "- Jobbar i :: \n"
                      "- Relasjon :: \n"
                      "- Kontekst :: \n\n"
                      "* Notat\n"))
           :unnarrowed t)

          ("o" "organisation" plain
           "- Føremål: %?\n- Overordna: \n"
           :target (file+head "organisasjonar/%<%Y%m%d%H%M%S>-${slug}.org"
                              "#+title: ${title}\n#+filetags: :organisasjon:\n")
           :unnarrowed t)

          ("p" "project" plain
           "- Klient/Org: \n- Overordna: \n* Mål\n%?\n* Oppgåver\n* Notat\n"
           :target (file+head "prosjekt/%<%Y%m%d%H%M%S>-${slug}.org"
                              "#+title: ${title}\n#+filetags: :prosjekt:%^{Type|jobb|personleg}:\n")
           :unnarrowed t)

          ("h" "homelab" plain "%?"
           :target (file+head "heimelab/%<%Y%m%d%H%M%S>-${slug}.org"
                              "#+title: ${title}\n#+filetags: :heimelab:personleg:\n")
           :unnarrowed t)

          ("b" "hobby" plain "%?"
           :target (file+head "hobbiar/%<%Y%m%d%H%M%S>-${slug}.org"
                              "#+title: ${title}\n#+filetags: :hobby:personleg:%^{Type|te|spel|bøker|fotball|tv_film}:\n")
           :unnarrowed t)))

  ;; ── Person finder: filter roam to :folk:-tagged nodes ─────────
  (defun my/roam-finn-folk ()
    "Finn eller lag ein person-node (tagga :folk:)."
    (interactive)
    (org-roam-node-find
     nil nil
     (lambda (node) (member "folk" (org-roam-node-tags node)))))

  ;; ── Dailies: tasks, groceries, hour schedule ──────────────────
  (setq org-roam-dailies-directory "dagleg/"
        org-roam-dailies-capture-templates
        `(("d" "default" entry "* %?"
           :target (file+head "%<%Y-%m-%d>.org"
                              ,(concat
                                "#+title: %<%Y-%m-%d> %(my/norske-dag-namn)\n\n"
                                "* Dagsmål\n- [ ] \n\n"
                                "* Handleliste\n- [ ] \n\n"
                                "* Dagsplan\n"
                                "| Time  | Plan |\n|-------+-------|\n"
                                (mapconcat (lambda (h)
                                              (format "| %02d:00 |       |" h))
                                            (number-sequence 7 23) "\n")
                                "\n\n* Notat\n"))))))

;; ── Keybind for the person finder ────────────────────────────────
(map! :leader
      (:prefix ("n r" . "roam")
       :desc "Finn folk" "f" #'my/roam-finn-folk))

;; ── Agenda views: work / private split ───────────────────────────
(after! org-agenda
  (setq org-agenda-custom-commands
        '(("w" "Work"
           ((agenda "" ((org-agenda-span 'day)))
            (tags-todo "jobb")))

          ("p" "Private"
           ((agenda "" ((org-agenda-span 'day)))
            (tags-todo "personleg|heimelab"))))))
