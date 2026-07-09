;;; +org.el -*- lexical-binding: t; -*-
;;; Andrehjerne-konfigurasjon: org-roam, dailies, fangst (capture), agenda.
;;; Lasta frå config.el via (load! "+org").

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

;; ── Agenda og filer ─────────────────────────────────────────────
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

;; ── Auto-oppdater #+lastmod: ved lagring ────────────────────────
;; Set "#+lastmod: [inaktivt stempel]" øvst i ei fil, so blir det
;; oppdatert automatisk kvar gong du lagrar. Berre org-filer, og
;; berre om nykelordet finst frå før — elles skjer ingenting.
(setq time-stamp-active t
      time-stamp-start "#\\+lastmod:[ \t]*"
      time-stamp-end "$"
      time-stamp-format "[%Y-%m-%d %a]")

(add-hook 'before-save-hook
          (lambda ()
            (when (derived-mode-p 'org-mode)
              (time-stamp))))

(after! org
  (setq org-todo-keywords
        '((sequence "TODO(t)" "NEXT(n)" "WAIT(w@)" "|" "DONE(d)" "KILL(k)"))))

;; ── Fangst-malar (capture) ──────────────────────────────────────
(after! org
  (setq org-capture-templates
        '(("t" "Task -> inbox" entry (file "innboks.org")
           "* TODO %?\n%U\n%i")
          ("w" "Work task" entry (file+headline "jobb.org" "Oppgåver")
           "* TODO %?\n%U")
          ("p" "Private task" entry (file+headline "personleg.org" "Oppgåver")
           "* TODO %?\n%U")
          ("m" "Meeting" entry (file "innboks.org")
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

          ;; ── Person: eitt namnerom ────────────────────────────────
          ;; Type og Relasjon er faste prompt. Relasjon har "ingen" som
          ;; eksplisitt val — gjev ein rein tag (:ingen:) du kan sortere
          ;; på ("vis meg dei eg ikkje har plassert"). Domene/felt legg du
          ;; til fritt seinare med org-roam-tag-add (open akse).
          ("f" "person" plain
           "%?"
           :target (file+head
                    "person/%<%Y%m%d%H%M%S>-${slug}.org"
                    ,(concat
                      ":PROPERTIES:\n:EPOST:\n:TLF:\n:BURSDAG:\n:END:\n"
                      "#+title: ${title}\n"
                      "#+filetags: :person:%^{Type|personleg|jobb|offentleg}:"
                      "%^{Relasjon|familie|ven|kjenning|kollega|ingen}:\n\n"
                      "- Kontekst :: \n\n"
                      "* Notat\n"))
           :unnarrowed t)

          ("o" "organisation" plain
           "- Føremål: %?\n- Overordna: \n"
           :target (file+head "organisasjon/%<%Y%m%d%H%M%S>-${slug}.org"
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
           :target (file+head "hobby/%<%Y%m%d%H%M%S>-${slug}.org"
                              "#+title: ${title}\n#+filetags: :hobby:personleg:%^{Type|te|spel|bøker|fotball|tv_film}:\n")
           :unnarrowed t)))

  ;; ── Person-finnar: filtrer roam til :person:-tagga nodar ──────
  (defun my/roam-finn-person ()
    "Finn eller lag ein person-node (tagga :person:)."
    (interactive)
    (org-roam-node-find
     nil nil
     (lambda (node) (member "person" (org-roam-node-tags node)))))

  ;; ── Dailies: oppgåver, handleliste, timeplan ──────────────────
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

;; ── Tastebinding (keybind) for person-finnaren ──────────────────
;; NB: IKKJE bruk "f" her — det er Doom sin standard org-roam-node-find.
;; "p" er ledig under SPC n r og går til person-finnaren.
(map! :leader
      (:prefix ("n r" . "roam")
       :desc "Find person" "p" #'my/roam-finn-person))

;; ── Agenda-visningar: jobb / privat-deling ───────────────────────
(after! org-agenda
  (setq org-agenda-custom-commands
        '(("w" "Work"
           ((agenda "" ((org-agenda-span 'day)))
            (tags-todo "jobb")))

          ("p" "Private"
           ((agenda "" ((org-agenda-span 'day)))
            (tags-todo "personleg|heimelab"))))))
