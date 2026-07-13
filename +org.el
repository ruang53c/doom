;;; +org.el -*- lexical-binding: t; -*-
;;; Second brain configuration: org-roam, dailies, capture, agenda.
;;; Loaded from config.el via (load! "+org").

;; ── Norwegian calendar ──────────────────────────────────────────
(defvar my/norske-dagar
  ["søndag" "måndag" "tysdag" "onsdag" "torsdag" "fredag" "laurdag"]
  "Norwegian day names, indexed from Sunday (0).")

(defun my/norske-dag-namn ()
  "Return today's day name in Norwegian, capitalised."
  (capitalize
   (aref my/norske-dagar
         (string-to-number (format-time-string "%w")))))

(setq calendar-day-name-array
      ["Søndag" "Måndag" "Tysdag" "Onsdag" "Torsdag" "Fredag" "Laurdag"]
      calendar-month-name-array
      ["Januar" "Februar" "Mars" "April" "Mai" "Juni"
       "Juli" "August" "September" "Oktober" "November" "Desember"])

;; Norwegian day names in timestamps (org-time-stamp etc.). NB: requires
;; nn_NO.UTF-8 on the system (NixOS: i18n.supportedLocales; WSL:
;; locale-gen). If the locale is missing, nothing breaks — you get English.
(setq system-time-locale "nn_NO.UTF-8")

;; ── Agenda and files ─────────────────────────────────────────────
;; Flat structure for Orgzly compatibility: all org files live directly
;; in ~/org/. Fixed files use __ prefix (sorts to top, clearly system
;; files). Roam notes use YYYYMMDD-slug.org. Dailies use YYYY-MM-DD.org
;; in dagleg/ subdirectory (Orgzly reads subdirectories). Roam work notes
;; live in roam-jobb/ (subdirectory, invisible to Orgzly — no work on
;; private phone). Templates live in mal/ (subdirectory, excluded from
;; roam + invisible to Orgzly).
;;
;; NB: org-roam matches org-roam-file-exclude-regexp against the path
;; RELATIVE to org-roam-directory (no leading slash) — hence "^__" and
;; "^mal/", not "/__" and "/mal/". A list of regexps is accepted and
;; easier to read than one big alternation.
;; Verify with: (org-roam-file-p "~/org/__innboks.org") => nil
(setq org-directory "~/org/"
      org-roam-directory "~/org/"
      org-roam-file-exclude-regexp '("^__" "^mal/")
      org-roam-dailies-directory "dagleg/"
      org-agenda-files (list "~/org/__innboks.org"
                             "~/org/__jobb.org"
                             "~/org/__personleg.org"
                             "~/org/__kalender.org")
      org-log-done 'time
      org-agenda-start-on-weekday 1)

;; NB: the __ agenda files must exist before the first org-agenda run,
;; or Emacs will prompt about non-existent agenda files on every new
;; machine. Create them once (with #+title:) and commit them:
;;   for f in __innboks __jobb __personleg __kalender __onskeliste; do
;;     [ -e ~/org/$f.org ] || printf '#+title: %s\n' "$f" > ~/org/$f.org
;;   done

;; ── Refile: send single roam TODOs into the agenda files ─────────
;; Roam is reference; individual tasks can be refiled (SPC m r) to a
;; file the agenda sees. Both headings (maxlevel 3) AND the file itself
;; are valid targets, so you can refile to the top of __personleg.org even
;; if it has no "Oppgåver" heading yet.
(setq org-refile-targets
      '(("~/org/__personleg.org" :maxlevel . 3)
        ("~/org/__jobb.org"      :maxlevel . 3)
        ("~/org/__innboks.org"   :maxlevel . 3))
      org-refile-use-outline-path 'file      ; show file name in target path
      org-outline-path-complete-in-steps nil ; complete full path at once
      org-refile-allow-creating-parent-nodes 'confirm) ; create new heading if needed

;; ── Auto-update #+lastmod: on save ──────────────────────────────
;; Put "#+lastmod: [inactive timestamp]" at the top of a file, and it
;; will be updated automatically every time you save. Org files only,
;; and only if the keyword already exists — otherwise nothing happens.
;; All roam capture templates include #+lastmod: so it works everywhere.
(setq time-stamp-active t
      time-stamp-start "#\\+lastmod:[ \t]*"
      time-stamp-end "$"
      time-stamp-format "[%Y-%m-%d %a]")

(add-hook 'before-save-hook
          (lambda ()
            (when (derived-mode-p 'org-mode)
              (time-stamp))))

;; ── TODO keywords and strikethrough ─────────────────────────────
;; Strikethrough enables +text+ rendering for cancelled wishlist items.
(after! org
  (setq org-todo-keywords
        '((sequence "TODO(t)" "NEXT(n)" "WAIT(w@)" "|" "DONE(d)" "KILL(k)"))
        org-fontify-strikethrough t))

;; ── Capture templates (flat files) ──────────────────────────────
(after! org
  (setq org-capture-templates
        '(("t" "Task -> inbox" entry (file "innboks.org")
           "* TODO %?\n%U\n%i")
          ("w" "Work task" entry (file+headline "jobb.org" "Oppgåver")
           "* TODO %?\n%U")
          ("p" "Private task" entry (file+headline "personleg.org" "Oppgåver")
           "* TODO %?\n%U")
          ("m" "Meeting" entry (file "innboks.org")
           "* Møte: %? :møte:\n%U\n- Deltakarar: \n")
          ;; ── Ønskeliste ────────────────────────────────────────────
          ;; Adds a TODO item to __onskeliste.org under a chosen category
          ;; heading. my/onskeliste-finn-kategori positions point and
          ;; creates the heading (and file headers) if needed.
          ("W" "Ønskeliste" entry
           (file+function "~/org/onskeliste.org" my/onskeliste-finn-kategori)
           "* TODO %^{Tittel}\n:PROPERTIES:\n:PRIS: %^{Pris}\n:LENKJE: %^{Lenkje}\n:LAGT_TIL: %U\n:END:\n"))))

;; ── Org-roam ────────────────────────────────────────────────────
;; Directory structure — flat for Orgzly compatibility:
;;   ~/org/                  roam root (all personal notes)
;;   ~/org/dagleg/           dailies (subdir, readable by Orgzly)
;;   ~/org/roam-jobb/        work-only roam notes (subdir, invisible to Orgzly)
;;   ~/org/mal/              template files (subdir, excluded from roam + Orgzly)
;;   ~/org/__*.org           fixed files (agenda, ønskeliste — excluded from roam)
;; Category is TAG, not folder. The system grows via tags without new
;; folders or config changes. Templates set the category tag automatically.
;; All templates include #+lastmod: so the before-save-hook can track
;; when each note was last edited — important for reference documents
;; that may become outdated.
(after! org-roam
  (setq org-roam-capture-templates
        `(("d" "default" plain "%?"
           :target (file+head "notat/%<%Y%m%d>-${slug}.org"
                              ,(concat
                                "#+title: ${title}\n"
                                "#+lastmod: [" (format-time-string "%Y-%m-%d %a") "]\n"
                                "#+filetags: :personleg:\n"))
           :unnarrowed t)

          ("w" "work note" plain "%?"
           :target (file+head "notat-jobb/%<%Y%m%d>-${slug}.org"
                             ,(concat
                               "#+title: ${title}\n"
                               "#+lastmod: [" (format-time-string "%Y-%m-%d %a") "]\n"
                               "#+filetags: :jobb:\n"))
           :unnarrowed t)

          ;; ── Person ───────────────────────────────────────────────
          ;; Category and Relation are fixed prompts. Relation has "ingen"
          ;; (none) as an explicit choice — gives a clean tag (:ingen:) you
          ;; can filter on. All persons live in the roam root; the category
          ;; tag (jobb/personleg/offentleg) makes the distinction, and
          ;; my/roam-finn-person filters on :person: tag, not folder.
          ;; Field/domain: org-roam-tag-add.
          ("p" "person" plain
           "%?"
           :target (file+head
                    "%notat/<%Y%m%d>-${slug}.org"
                    ,(concat
                      ":PROPERTIES:\n:EPOST:\n:TLF:\n:BURSDAG:\n:END:\n"
                      "#+title: ${title}\n"
                      "#+lastmod: [" (format-time-string "%Y-%m-%d %a") "]\n"
                      "#+filetags: :person:%^{Kategori|personleg|jobb|offentleg}:"
                      "%^{Relasjon|familie|ven|kjenning|kollega|ingen}:\n\n"
                      "- Kontekst :: \n\n"
                      "* Notat\n"))
           :unnarrowed t)

          ;; ── Organisation (tag, lives in roam root) ─────────────────
          ("o" "organisation" plain
           "- Føremål: %?\n- Overordna: \n"
           :target (file+head "notat/%<%Y%m%d>-${slug}.org"
                              ,(concat
                                "#+title: ${title}\n"
                                "#+lastmod: [" (format-time-string "%Y-%m-%d %a") "]\n"
                                "#+filetags: :organisasjon:\n"))
           :unnarrowed t)

          ;; ── Project (tag, lives in roam root) ─────────────────────
          ("j" "project" plain
           "- Klient/Org: \n- Overordna: \n* Mål\n%?\n* Oppgåver\n* Notat\n"
           :target (file+head "notat/%<%Y%m%d>-${slug}.org"
                              ,(concat
                                "#+title: ${title}\n"
                                "#+lastmod: [" (format-time-string "%Y-%m-%d %a") "]\n"
                                "#+filetags: :prosjekt:\n"))
           :unnarrowed t)

          ;; ── Homelab (tag, lives in roam root) ─────────────────────
          ("l" "homelab" plain "%?"
           :target (file+head "notat/%<%Y%m%d>-${slug}.org"
                              ,(concat
                                "#+title: ${title}\n"
                                "#+lastmod: [" (format-time-string "%Y-%m-%d %a") "]\n"
                                "#+filetags: :heimelab:personleg:\n"))
           :unnarrowed t)

          ;; ── Hobby (tag, lives in roam root) ────────────────────────
          ("h" "hobby" plain "%?"
           :target (file+head "notat/%<%Y%m%d>-${slug}.org"
                              ,(concat
                                "#+title: ${title}\n"
                                "#+lastmod: [" (format-time-string "%Y-%m-%d %a") "]\n"
                                "#+filetags: :hobby:personleg:%^{Kategori|te|spel|bøker|fotball|tv_film}:\n"))
           :unnarrowed t)

          ;; ── Tea (template body in ~/org/mal/te.org) ───────────────
          ;; One PROPERTIES drawer at the top: org-roam inserts :ID: into
          ;; the existing drawer (because head starts with :PROPERTIES:),
          ;; so metadata and ID share the drawer. Template file has body only.
          ("t" "tea" plain
           (file "~/org/mal/te.org")
           :target (file+head
                    "notat/%<%Y%m%d>-${slug}.org"
                    ,(concat
                      ":PROPERTIES:\n"
                      ":ÅRGANG: %^{Årgang (år, t.d. 2026)}\n"
                      ":SESONG: %^{Sesong|vår|sommar|haust|vinter}\n"
                      ":KJØPT_FRÅ: %^{Vendor}\n"
                      ":PRIS: %^{Pris (kr/100g)}\n"
                      ":VURDERING:\n"
                      ":END:\n"
                      "#+title: ${title}\n"
                      "#+lastmod: [" (format-time-string "%Y-%m-%d %a") "]\n"
                      "#+filetags: :te:hobby:personleg:%^{Kategori|oolong|kvit|svart|grøn|gul|pu-erh|urte}:%^{Land|kina|vietnam|india|japan|taiwan|nepal}:\n"))
           :unnarrowed t)

          ;; ── Games (template body in ~/org/mal/spel.org) ───────────
          ;; Category = format (dataspel/brettspel) as prompt. Genre,
          ;; game mode and platform are added manually with org-roam-tag-add
          ;; (free tags, cross formats). Multiple tags per game is natural.
          ;; STARTA/VURDERING are empty, filled later.
          ;; One drawer at top (ID + metadata share it); template file = body.
          ("g" "game" plain
           (file "~/org/mal/spel.org")
           :target (file+head
                    "notat/%<%Y%m%d>-${slug}.org"
                    ,(concat
                      ":PROPERTIES:\n:UTGITT: %^{Utgitt (fyrste utgjeving, år)}\n:STARTA:\n:VURDERING:\n:END:\n"
                      "#+title: ${title}\n"
                      "#+lastmod: [" (format-time-string "%Y-%m-%d %a") "]\n"
                      "#+filetags: :spel:hobby:personleg:%^{Kategori|dataspel|brettspel}:\n"))
           :unnarrowed t)

          ;; ── Books (template body in ~/org/mal/boker.org) ───────────
          ;; Main split sakprosa/skjønnlitteratur as prompt; finer form
          ;; (fagbok, dikt, teikneserie …) as free tags (org-roam-tag-add).
          ;; SIDER is a prompt — press RET if you don't have the book yet;
          ;; fill later with org-set-property. STARTA/FERDIG/VURDERING empty.
          ;; One drawer at top (ID + metadata share it); template file = body.
          ("b" "book" plain
           (file "~/org/mal/boker.org")
           :target (file+head
                    "notat/%<%Y%m%d>-${slug}.org"
                    ,(concat
                      ":PROPERTIES:\n:UTGITT: %^{Utgitt (fyrste utgjeving, år)}\n:SIDER: %^{Sidetal}\n:STARTA:\n:FERDIG:\n:VURDERING:\n:END:\n"
                      "#+title: ${title}\n"
                      "#+lastmod: [" (format-time-string "%Y-%m-%d %a") "]\n"
                      "#+filetags: :bøker:hobby:personleg:%^{Kategori|sakprosa|skjønnlitteratur}:\n"))
           :unnarrowed t)))

  ;; ── Person finder: filter roam to :person:-tagged nodes ──────────
  (defun my/roam-finn-person ()
    "Find or create a person node (tagged :person:)."
    (interactive)
    (org-roam-node-find
     nil nil
     (lambda (node) (member "person" (org-roam-node-tags node)))))

  ;; ── Tag overview: list all tags in the database ────────────────
  ;; Generates the list from the roam db, so it is ALWAYS correct — no
  ;; manual maintenance. Select a tag to see all nodes with it.
  (defun my/roam-tag-oversikt ()
    "Show all roam tags with node counts; select one to filter."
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

  ;; ── Dailies: tasks, shopping list, time plan ───────────────────
  ;; Dailies land in ~/org/dagleg/ (subdirectory, readable by Orgzly).
  ;; Filename: YYYY-MM-DD.org (e.g. 2026-07-10.org).
  ;; NB: daily checkboxes are NOT in the agenda (only __ files are
  ;; agenda files) — by design; tasks that matter get refiled.
  (setq org-roam-dailies-capture-templates
        `(("d" "default" entry "* %?"
           :target (file+head "%<%Y-%m-%d>.org"
                              ,(concat
                                "#+title: %<%Y-%m-%d> %(my/norske-dag-namn)\n"
                                "#+lastmod: [" (format-time-string "%Y-%m-%d %a") "]\n\n"
                                "* Dagsmål\n- [ ] \n\n"
                                "* Handleliste\n- [ ] \n\n"
                                "* Dagsplan\n"
                                "| Time  | Plan |\n|-------+-------|\n"
                                (mapconcat (lambda (h)
                                              (format "| %02d:00 |       |" h))
                                            (number-sequence 7 23) "\n")
                                "\n\n* Notat\n"))))))

;; ── Ønskeliste functions ────────────────────────────────────────
;; my/onskeliste-finn-kategori: positions point under a chosen category
;; heading in __onskeliste.org. Creates the heading (and file headers) if
;; they don't exist yet. Used by the "W" capture template.

(defun my/onskeliste-finn-kategori ()
  "Position point under a chosen wishlist category in the current buffer.
Creates the category heading if it doesn't exist. Also adds file
headers (#+title, #+filetags, #+lastmod) if the buffer is empty."
  (org-mode)
  (when (= (point-min) (point-max))
    (insert "#+title: Ønskeliste\n"
            "#+filetags: :hobby:personleg:\n"
            "#+lastmod: [" (format-time-string "%Y-%m-%d %a") "]\n\n"))
  (let ((cat (completing-read
              "Kategori: "
              '("Spel" "Bøker" "Datamaskinvare"
                "Spelldatamaskinvare" "Lyd" "Anna"))))
    (goto-char (point-min))
    (if (re-search-forward
         (format "^\\* %s$" (regexp-quote cat)) nil t)
        (org-end-of-subtree)
      (goto-char (point-max))
      (unless (bolp) (insert "\n"))
      (insert (format "* %s\n" cat))
      (goto-char (point-max)))))

;; my/onskeliste-sorter: sorts entries under each top-level heading by TODO
;; state (?o = TODO order in org-sort-entries). TODO items rise to the top;
;; DONE/KILL sink to the bottom. Run periodically to keep the file tidy.

(defun my/onskeliste-sorter ()
  "Sort all top-level headings in __onskeliste.org by TODO state.
TODO items rise to the top; DONE/KILL sink to the bottom within
each category."
  (interactive)
  (find-file "~/org/__onskeliste.org")
  (org-map-entries
   (lambda ()
     (org-sort-entries nil ?o))
   "LEVEL=1" 'file))

;; ── Dired: hide timestamped files in ~/org (DISABLED) ───────────
;; Commented out for now — dailies live in dagleg/ so root only has
;; roam notes + __-prefixed fixed files, which is manageable without
;; omit. Re-enable later if root becomes too cluttered.
;; Toggle with M-o (dired-omit-mode) to see hidden files if re-enabled.
;;
;; (defun my/org-dired-omit ()
;;   "Enable omit-mode with roam patterns, only in the org directory."
;;   (require 'dired-x)
;;   (when (file-in-directory-p default-directory org-roam-directory)
;;     (setq-local dired-omit-files
;;                 (concat dired-omit-files
;;                         "\\|^[0-9]\\{8\\}\\(T[0-9]\\{4\\}\\)?-" ; 8-digit (+opt time)
;;                         "\\|^[0-9]\\{14\\}-"                    ; old 14-digit
;;                         "\\|^[0-9]\\{4\\}-[0-9]\\{2\\}-[0-9]\\{2\\}\\.org$")) ; dailies
;;     (dired-omit-mode 1)))
;;
;; (add-hook 'dired-mode-hook #'my/org-dired-omit)

;; ── Keybinding for person finder ────────────────────────────────
;; NB: Do NOT use "f" here — that is Doom's default org-roam-node-find.
;; "p" is free under SPC n r and goes to the person finder.
(map! :leader
      (:prefix ("n r" . "roam")
       :desc "Find person" "p" #'my/roam-finn-person))

;; ── Agenda views: work / private split ───────────────────────────
(after! org-agenda
  (setq org-agenda-custom-commands
        '(("w" "Work"
           ((agenda "" ((org-agenda-span 'day)))
            (tags-todo "jobb")))

          ("p" "Private"
           ((agenda "" ((org-agenda-span 'day)))
            (tags-todo "personleg|heimelab"))))))
