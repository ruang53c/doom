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

;; Norske dagsnamn i tidsstempel (org-time-stamp o.l.). NB: krev at
;; nn_NO.UTF-8 finst på systemet (NixOS: i18n.supportedLocales; WSL:
;; locale-gen). Manglar locale-en, skjer ingenting — då får du engelsk.
(setq system-time-locale "nn_NO.UTF-8")

;; ── Agenda og filer ─────────────────────────────────────────────
(setq org-directory "~/org/"
      ;; Roam-rota eksplisitt sett. Capture-mål utan mappe-prefiks landar
      ;; her; berre jobb/ og dagleg/ er undermapper.
      org-roam-directory "~/org/roam/"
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
;; Mappestruktur — berre to undermapper; alt anna ligg i roam-rota:
;;   ~/org/roam/jobb/    reint jobb-innhald (flyttbart som eining)
;;   ~/org/roam/dagleg/  dailies (org-roam-dailies krev eiga mappe)
;;   ~/org/roam/         alt anna (person, organisasjon, hobby …)
;; Kategori er TAG, ikkje mappe. Systemet veks på tags utan nye mapper
;; eller config-endringar. Malane set kategori-taggen automatisk.
(after! org-roam
  (setq org-roam-capture-templates
          '(("d" "default" plain "%?"
           :target (file+head "%<%Y%m%d%H%M%S>-${slug}.org"
                              "#+title: ${title}\n#+filetags: :personleg:\n")
           :unnarrowed t)

          ("w" "work note" plain "%?"
           :target (file+head "jobb/%<%Y%m%d%H%M%S>-${slug}.org"
                             "#+title: ${title}\n#+filetags: :jobb:\n")
           :unnarrowed t)

          ;; ── Person ───────────────────────────────────────────────
          ;; Type og Relasjon er faste prompt. Relasjon har "ingen" som
          ;; eksplisitt val — gjev ein rein tag (:ingen:) du kan sortere
          ;; på. Alle personar ligg i roam-rota; Type-taggen (jobb/
          ;; personleg/offentleg) gjer skiljet, og my/roam-finn-person
          ;; filtrerer på :person:-tag, ikkje mappe. Felt: org-roam-tag-add.
          ("f" "person" plain
           "%?"
           :target (file+head
                    "%<%Y%m%d%H%M%S>-${slug}.org"
                    ,(concat
                      ":PROPERTIES:\n:EPOST:\n:TLF:\n:BURSDAG:\n:END:\n"
                      "#+title: ${title}\n"
                      "#+filetags: :person:%^{Kategori|personleg|jobb|offentleg}:"
                      "%^{Relasjon|familie|ven|kjenning|kollega|ingen}:\n\n"
                      "- Kontekst :: \n\n"
                      "* Notat\n"))
           :unnarrowed t)

          ;; ── Organisasjon (tag, ligg i roam-rota) ─────────────────
          ("o" "organisation" plain
           "- Føremål: %?\n- Overordna: \n"
           :target (file+head "%<%Y%m%d%H%M%S>-${slug}.org"
                              "#+title: ${title}\n#+filetags: :organisasjon:\n")
           :unnarrowed t)

          ;; ── Prosjekt (tag, ligg i roam-rota) ─────────────────────
          ("p" "project" plain
           "- Klient/Org: \n- Overordna: \n* Mål\n%?\n* Oppgåver\n* Notat\n"
           :target (file+head "%<%Y%m%d%H%M%S>-${slug}.org"
                              "#+title: ${title}\n#+filetags: :prosjekt:\n")
           :unnarrowed t)

          ;; ── Heimelab (tag, ligg i roam-rota) ─────────────────────
          ("h" "homelab" plain "%?"
           :target (file+head "%<%Y%m%d%H%M%S>-${slug}.org"
                              "#+title: ${title}\n#+filetags: :heimelab:personleg:\n")
           :unnarrowed t)

          ;; ── Hobby (tag, ligg i roam-rota) ────────────────────────
          ("b" "hobby" plain "%?"
           :target (file+head "%<%Y%m%d%H%M%S>-${slug}.org"
                              "#+title: ${title}\n#+filetags: :hobby:personleg:%^{Kategori|te|spel|bøker|fotball|tv_film}:\n")
           :unnarrowed t)

          ;; ── Te (malinnhald i ~/org/mal/te.org) ───────────────────
          ("t" "tea" plain
           (file "~/org/mal/te.org")
           :target (file+head
                    "%<%Y%m%d%H%M%S>-${slug}.org"
                    "#+title: ${title}\n#+filetags: :te:hobby:personleg:%^{Kategori|oolong|kvit|svart|grøn|gul|pu-erh|urte}:%^{Land|kina|vietnam|india|japan|taiwan|nepal}:\n")
           :unnarrowed t)

          ;; ── Spel (malinnhald i ~/org/mal/spel.org) ───────────────
          ;; Kategori = format (dataspel/brettspel) som prompt. Sjanger
          ;; legg du til sjølv med org-roam-tag-add (fri tag, kryssar
          ;; formata). Utviklar/publisher → organisasjon-node,
          ;; speldesignar → person-node i malfila.
          ("s" "game" plain
           (file "~/org/mal/spel.org")
           :target (file+head
                    "%<%Y%m%d%H%M%S>-${slug}.org"
                    "#+title: ${title}\n#+filetags: :spel:hobby:personleg:%^{Kategori|dataspel|brettspel}:\n")
           :unnarrowed t)

          ;; ── Bøker (malinnhald i ~/org/mal/boker.org) ─────────────
          ;; Hovudskilje sakprosa/skjønnlitteratur som prompt; finare form
          ;; (fagbok, dikt, teikneserie …) som frie tags (org-roam-tag-add).
          ;; Forfattar lenkast til person-node i malfila.
          ("k" "book" plain
           (file "~/org/mal/boker.org")
           :target (file+head
                    "%<%Y%m%d%H%M%S>-${slug}.org"
                    "#+title: ${title}\n#+filetags: :bøker:hobby:personleg:%^{Kategori|sakprosa|skjønnlitteratur}:\n")
           :unnarrowed t)))

  ;; ── Person-finnar: filtrer roam til :person:-tagga nodar ──────
  (defun my/roam-finn-person ()
    "Finn eller lag ein person-node (tagga :person:)."
    (interactive)
    (org-roam-node-find
     nil nil
     (lambda (node) (member "person" (org-roam-node-tags node)))))

  ;; ── Tag-oversikt: list alle tags som finst i databasen ────────
  ;; Genererer lista frå roam-db-en, so ho er ALLTID korrekt — inga
  ;; manuell vedlikehald. Vel ein tag for å sjå alle nodar med han.
  (defun my/roam-tag-oversikt ()
    "Vis alle roam-tags med tal på nodar; vel ein for å filtrere."
    (interactive)
    (let* ((tags (org-roam-db-query
                  [:select [tag (funcall count tag)]
                   :from tags :group-by tag :order-by tag]))
           (val (completing-read
                 "Tag (vis nodar): "
                 (mapcar (lambda (r) (format "%s (%d)" (car r) (cadr r)))
                         tags))))
      (org-roam-node-find
       nil nil
       (lambda (node)
         (member (car (split-string val " ")) (org-roam-node-tags node))))))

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
