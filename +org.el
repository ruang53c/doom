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
;; Folder structure (Orgzly skips only folders with "roam" in the name,
;; so ordinary subfolders sync fine to the phone):
;;   ~/org/                agenda + system files (jobb.org, personleg.org,
;;                         innboks.org, kalender.org, onskeliste.org)
;;   ~/org/notat/          personal roam notes
;;   ~/org/notat-jobb/     work roam notes (roam-indexed for backlinks,
;;                         but gitignored — stays local, never pushed)
;;   ~/org/dagleg/         dailies (YYYY-MM-DD.org)
;;   ~/org/mal/            template bodies (excluded from roam)
;; Category is TAG, not folder.
;;
;; Agenda/system files live in ~/org/ root and must be EXCLUDED from roam
;; (they are task lists, not knowledge notes). org-roam matches
;; org-roam-file-exclude-regexp against the path RELATIVE to
;; org-roam-directory (no leading slash) — so agenda files are excluded by
;; name, and templates by the "^mal/" prefix.
;; Verify with: (org-roam-file-p "~/org/jobb.org") => nil
(setq org-directory "~/org/"
      org-roam-directory "~/org/"
      org-roam-file-exclude-regexp
      '("^\\(innboks\\|jobb\\|personleg\\|kalender\\|onskeliste\\|bursdagar\\)\\.org$"
        "^mal/")
      org-roam-dailies-directory "dagleg/"
      org-agenda-files (list "~/org/innboks.org"
                             "~/org/jobb.org"
                             "~/org/personleg.org"
                             "~/org/kalender.org"
                             "~/org/bursdagar.org")
      org-log-done 'time
      org-agenda-start-on-weekday 1)

;; NB: the agenda files must exist before the first org-agenda run, or
;; Emacs will prompt about non-existent agenda files on every new machine.
;; Create them once (with #+title:) and commit them:
;;   for f in innboks jobb personleg kalender onskeliste; do
;;     [ -e ~/org/$f.org ] || printf '#+title: %s\n' "$f" > ~/org/$f.org
;;   done

;; ── Refile: send single roam TODOs into the agenda files ─────────
;; Roam is reference; individual tasks can be refiled (SPC m r) to a
;; file the agenda sees. Both headings (maxlevel 3) AND the file itself
;; are valid targets, so you can refile to the top of personleg.org even
;; if it has no "Oppgåver" heading yet.
(setq org-refile-targets
      '(("~/org/personleg.org" :maxlevel . 3)
        ("~/org/jobb.org"      :maxlevel . 3)
        ("~/org/innboks.org"   :maxlevel . 3))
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
        org-fontify-strikethrough t
        ;; Consistent spacing: always one blank line before a new heading
        ;; (e.g. wishlist entries under a category), never forced before
        ;; plain list items. Keeps captured entries readable and uniform.
        org-blank-before-new-entry '((heading . t)
                                     (plain-list-item . nil))))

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
          ;; Adds a TODO item to onskeliste.org under a chosen category
          ;; heading. my/onskeliste-finn-kategori positions point and
          ;; creates the heading (and file headers) if needed.
          ("W" "Wishlist" entry
           (file+function "~/org/onskeliste.org" my/onskeliste-finn-kategori)
           "* TODO %^{Tittel}\n:PROPERTIES:\n:PRIS: %^{Pris}\n:LENKJE: %^{Lenkje}\n:LAGT_TIL: %U\n:END:\n"))))

;; ── Org-roam ────────────────────────────────────────────────────
;; Directory structure:
;;   ~/org/notat/            personal roam notes
;;   ~/org/notat-jobb/       work roam notes (indexed for backlinks, gitignored)
;;   ~/org/dagleg/           dailies
;;   ~/org/mal/              template bodies (excluded from roam)
;;   ~/org/*.org             agenda + system files (excluded from roam by name)
;; Category is TAG, not folder. The system grows via tags without new
;; folders or config changes. Templates set the category tag automatically.
;; All templates include #+lastmod: so the before-save-hook can track
;; when each note was last edited — important for reference documents
;; that may become outdated.
(after! org-roam
  (setq org-roam-capture-templates
        `(("d" "Default" plain "%?"
           :target (file+head "notat/%<%Y%m%d>-${slug}.org"
                              ,(concat
                                "#+title: ${title}\n"
                                "#+lastmod: [" (format-time-string "%Y-%m-%d %a") "]\n"
                                "#+filetags: :personleg:\n"))
           :unnarrowed t)

          ;; ── Person ───────────────────────────────────────────────
          ;; Category and Relation are fixed prompts. Relation has "ingen"
          ;; (none) as an explicit choice — gives a clean tag (:ingen:) you
          ;; can filter on. All persons live in the roam root; the category
          ;; tag (jobb/personleg/offentleg) makes the distinction, and
          ;; my/roam-finn-person filters on :person: tag, not folder.
          ;; Field/domain: org-roam-tag-add.
          ("p" "Person" plain
           "%?"
           :target (file+head
                    "notat/%<%Y%m%d>-${slug}.org"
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
          ("o" "Organisation" plain
           "- Føremål: %?\n- Overordna: \n"
           :target (file+head "notat/%<%Y%m%d>-${slug}.org"
                              ,(concat
                                "#+title: ${title}\n"
                                "#+lastmod: [" (format-time-string "%Y-%m-%d %a") "]\n"
                                "#+filetags: :organisasjon:\n"))
           :unnarrowed t)

          ;; ── Project (tag, lives in roam root) ─────────────────────
          ("j" "Project" plain
           "- Klient/Org: \n- Overordna: \n* Mål\n%?\n* Oppgåver\n* Notat\n"
           :target (file+head "notat/%<%Y%m%d>-${slug}.org"
                              ,(concat
                                "#+title: ${title}\n"
                                "#+lastmod: [" (format-time-string "%Y-%m-%d %a") "]\n"
                                "#+filetags: :prosjekt:\n"))
           :unnarrowed t)

          ;; ── Homelab (tag, lives in roam root) ─────────────────────
          ("l" "Homelab" plain "%?"
           :target (file+head "notat/%<%Y%m%d>-${slug}.org"
                              ,(concat
                                "#+title: ${title}\n"
                                "#+lastmod: [" (format-time-string "%Y-%m-%d %a") "]\n"
                                "#+filetags: :heimelab:personleg:\n"))
           :unnarrowed t)

          ;; ── Hobby (tag, lives in roam root) ────────────────────────
          ("y" "Hobby" plain "%?"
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
          ("t" "Tea" plain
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
          ("g" "Game" plain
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
          ("b" "Book" plain
           (file "~/org/mal/boker.org")
           :target (file+head
                    "notat/%<%Y%m%d>-${slug}.org"
                    ,(concat
                      ":PROPERTIES:\n:UTGITT: %^{Utgitt (fyrste utgjeving, år)}\n:SIDER: %^{Sidetal}\n:STARTA:\n:FERDIG:\n:VURDERING:\n:END:\n"
                      "#+title: ${title}\n"
                      "#+lastmod: [" (format-time-string "%Y-%m-%d %a") "]\n"
                      "#+filetags: :bøker:hobby:personleg:%^{Kategori|sakprosa|skjønnlitteratur}:\n"))
           :unnarrowed t)

          ;; ═══ JOBB — all templates write to notat-jobb/ (gitignored, ═══
          ;; local only). Body in mal/ (public template, no sensitive data).
          ;; Persons (prosjektleiar, deltakarar) link to normal person
          ;; nodes in notat/ (contact info is public per organisation).

          ;; ── Work note: general work reference (arkitektur, system) ──
          ("w" "Work note" plain "%?"
           :target (file+head "notat-jobb/%<%Y%m%d>-${slug}.org"
                             ,(concat
                               "#+title: ${title}\n"
                               "#+lastmod: [" (format-time-string "%Y-%m-%d %a") "]\n"
                               "#+filetags: :jobb:\n"))
           :unnarrowed t)

          ;; ── Arbeidssak: sak / prosjekt / anskaffing ────────────────
          ;; One category prompt splits the three. Sak has no project lead
          ;; (leave blank); prosjekt/anskaffing link prosjektleiar to a
          ;; person node. Status is a tag (pågår/venter/avslutta), updated
          ;; with org-roam-tag-add. Title convention: "Sakstittel (SAKSNR)".
          ("c" "Case" plain
           (file "~/org/mal/sak.org")
           :target (file+head
                    "notat-jobb/%<%Y%m%d>-${slug}.org"
                    ,(concat
                      ":PROPERTIES:\n:SAKSNR: %^{Saksnr (frå saksystemet)}\n:FRIST:\n:END:\n"
                      "#+title: ${title}\n"
                      "#+lastmod: [" (format-time-string "%Y-%m-%d %a") "]\n"
                      "#+filetags: :jobb:%^{Kategori|sak|prosjekt|anskaffing}:pågår:\n"))
           :unnarrowed t)

          ;; ── Sikkerheitshending (NIST-livssyklus + NSM-rapportfelt) ──
          ;; LOKALT i notat-jobb/ (gitignored) — IOC-ar (IP, hash, domene,
          ;; brukarnamn, hostnamn) KAN skrivast fritt her. Men innhaldet
          ;; skal IKKJE kopierast til synka mapper, e-post eller Word utan
          ;; vurdering. KATEGORI = NSM-taksonomi. Tidspunkt med tidssone.
          ("i" "Incident" plain
           (file "~/org/mal/hending.org")
           :target (file+head
                    "notat-jobb/%<%Y%m%d>-${slug}.org"
                    ,(concat
                      ":PROPERTIES:\n"
                      ":KATEGORI: %^{Kategori|uautorisert-tilgang|kompromittering|forsøk|tenestenekt|rekognosering|støtande-innhald}\n"
                      ":ALVOR: %^{Alvor|låg|middels|høg|kritisk}\n"
                      ":OPPDAGA: %^{Oppdaga (t.d. 2026-07-13 14:30 +02)}\n"
                      ":RAPPORTERT:\n"
                      ":END:\n"
                      "#+title: ${title}\n"
                      "#+lastmod: [" (format-time-string "%Y-%m-%d %a") "]\n"
                      "#+filetags: :jobb:hending:open:\n"))
           :unnarrowed t)

          ;; ── ISMS-retningslinje (arbeidsdokument) ───────────────────
          ;; Work document for developing a policy; final version delivered
          ;; in Word. Not the policy itself — the working notes around it.
          ("v" "Governance (ISMS)" plain
           (file "~/org/mal/isms.org")
           :target (file+head
                    "notat-jobb/%<%Y%m%d>-${slug}.org"
                    ,(concat
                      "#+title: ${title}\n"
                      "#+lastmod: [" (format-time-string "%Y-%m-%d %a") "]\n"
                      "#+filetags: :jobb:isms:\n"))
           :unnarrowed t)

          ;; ── Møte ───────────────────────────────────────────────────
          ;; Links to sak/prosjekt/anskaffing/isms via "- Tilknytta ::"
          ;; (org-roam-node-insert) so they get the meeting as a backlink.
          ;; Deltakarar link to person nodes.
          ("m" "Meeting" plain
           (file "~/org/mal/mote.org")
           :target (file+head
                    "notat-jobb/%<%Y%m%d>-${slug}.org"
                    ,(concat
                      "#+title: ${title}\n"
                      "#+lastmod: [" (format-time-string "%Y-%m-%d %a") "]\n"
                      "#+filetags: :jobb:møte:\n"))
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

  ;; ── Bursdagar til agenda ───────────────────────────────────────
  ;; Roam person-nodar har eit :BURSDAG:-property, men roam er ikkje ei
  ;; agenda-fil, so bursdagane dukkar ikkje opp av seg sjølv. Denne
  ;; funksjonen les alle person-nodar som har BÅDE :BURSDAG: OG
  ;; :personleg:-tag, og genererer ~/org/bursdagar.org med eit årleg
  ;; repeterande stempel per bursdag. Den fila er ei agenda-fil (lagt til
  ;; i org-agenda-files), so bursdagane viser i agendaen kvart år.
  ;;
  ;; :BURSDAG: må vere på forma YYYY-MM-DD (t.d. 1985-03-14). Rader med
  ;; tomt eller ugyldig format blir hoppa over (med ei melding).
  ;;
  ;; Køyr på nytt når du har lagt til/endra bursdagar: M-x my/bursdagar-generer.
  ;; Jobb-kontaktar (utan :personleg:-tag) blir med vilje utelatne.
  (defun my/bursdagar-generer ()
    "Generer ~/org/bursdagar.org frå :BURSDAG: på :personleg: person-nodar."
    (interactive)
    (let* ((rader (org-roam-db-query
                   [:select [nodes:title nodes:id]
                    :from nodes]))
           (linjer '())
           (hoppa 0))
      (dolist (rad rader)
        (let* ((tittel (nth 0 rad))
               (id (nth 1 rad))
               (node (org-roam-node-from-id id))
               (tags (and node (org-roam-node-tags node)))
               (bursdag (and node
                             (cdr (assoc "BURSDAG"
                                         (org-roam-node-properties node))))))
          (when (and tags
                     (member "person" tags)
                     (member "personleg" tags)
                     bursdag
                     (not (string-empty-p (string-trim bursdag))))
            (if (string-match "\\`\\([0-9]\\{4\\}\\)-\\([0-9]\\{2\\}\\)-\\([0-9]\\{2\\}\\)\\'"
                              (string-trim bursdag))
                (push (format "* Bursdag: %s\n<%s +1y>\n"
                              tittel
                              (string-trim bursdag))
                      linjer)
              (setq hoppa (1+ hoppa))
              (message "Hoppa over ugyldig BURSDAG for %s: %s" tittel bursdag)))))
      (with-temp-file "~/org/bursdagar.org"
        (insert "#+title: Bursdagar\n")
        (insert "#+filetags: :bursdag:\n")
        (insert "# Autogenerert av my/bursdagar-generer — IKKJE rediger for hand.\n\n")
        (dolist (l (nreverse linjer))
          (insert l "\n")))
      (message "bursdagar.org: %d bursdagar%s"
               (length linjer)
               (if (> hoppa 0) (format ", %d hoppa over" hoppa) ""))))

  ;; ── Frist-peikar: push a deadline for a work note into the agenda ──
  ;; Work notes live in notat-jobb/ (gitignored, not an agenda file), so
  ;; their deadlines don't show in the agenda. This creates a GENERIC
  ;; pointer TODO in jobb.org (which IS an agenda file and IS synced):
  ;; only the SAKSNR + a link back to the local note, nothing sensitive.
  ;; Run this from inside a work note (case/incident/etc). It reads the
  ;; note's SAKSNR property (if any) and its ID, asks for a deadline date,
  ;; and appends a TODO with DEADLINE + a link under "* Fristar" in
  ;; jobb.org. The full note stays local; only the pointer is synced.
  (defun my/jobb-frist-peikar ()
    "Create a deadline pointer in jobb.org for the current work note.
Only the SAKSNR and a link are written to the synced agenda file — the
note content stays local in notat-jobb/."
    (interactive)
    (let* ((id (org-id-get))
           (saksnr (org-entry-get (point) "SAKSNR"))
           (title (or (org-get-title) (buffer-name)))
           (etikett (or saksnr title))
           (dato (org-read-date nil nil nil "Frist"))
           (lenkje (if id (format "[[id:%s][%s]]" id etikett) etikett)))
      (unless id
        (user-error "Notatet har ingen :ID: — køyr org-id-get-create fyrst"))
      (with-current-buffer (find-file-noselect "~/org/jobb.org")
        (goto-char (point-min))
        (unless (re-search-forward "^\\* Fristar$" nil t)
          (goto-char (point-max))
          (unless (bolp) (insert "\n"))
          (insert "* Fristar\n"))
        (org-end-of-subtree)
        (insert (format "\n** TODO %s\nDEADLINE: <%s>\n" lenkje dato))
        (save-buffer))
      (message "Frist lagt til jobb.org for: %s" etikett)))

  ;; ── Dailies: tasks, shopping list, time plan ───────────────────
  ;; Dailies land in ~/org/dagleg/ (subdirectory, readable by Orgzly).
  ;; Filename: YYYY-MM-DD.org (e.g. 2026-07-10.org).
  ;; NB: daily checkboxes are NOT in the agenda (only the root agenda
  ;; files are agenda files) — by design; tasks that matter get refiled.
  (setq org-roam-dailies-capture-templates
        `(("d" "Default" entry "* %?"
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
;; heading in onskeliste.org. Creates the heading (and file headers) if
;; they don't exist yet. Used by the "W" capture template.

(defun my/onskeliste-finn-kategori ()
  "Position point ON a chosen wishlist category heading in the current buffer.
Creates the category heading if it doesn't exist. Also adds file
headers (#+title, #+filetags, #+lastmod) if the buffer is empty.
Point is left ON the category heading line so org-capture sets
:target-entry-p and files the entry as a child (nested at level 2)."
  (org-mode)
  (when (= (point-min) (point-max))
    (insert "#+title: Ønskeliste\n"
            "#+filetags: :hobby:personleg:\n"
            "#+lastmod: [" (format-time-string "%Y-%m-%d %a") "]\n\n"))
  (let ((cat (completing-read
              "Kategori: "
              '("Spel" "Bøker" "Te" "Maskinvare" "Lyd" "Klede" "Anna"))))
    (goto-char (point-min))
    (if (re-search-forward
         (format "^\\* %s$" (regexp-quote cat)) nil t)
        ;; Category exists: leave point on its heading line.
        (goto-char (line-beginning-position))
      ;; Category doesn't exist: create it at end of file, then move
      ;; point back onto the new heading line. Ensure a blank line before
      ;; the new category so categories are visually separated.
      (goto-char (point-max))
      (skip-chars-backward "\n")
      (delete-region (point) (point-max))
      (insert "\n\n")
      (insert (format "* %s\n" cat))
      (forward-line -1)
      (goto-char (line-beginning-position)))))

;; my/onskeliste-sorter: sorts entries under each top-level heading by TODO
;; state (?o = TODO order in org-sort-entries). TODO items rise to the top;
;; DONE/KILL sink to the bottom. Run periodically to keep the file tidy.

(defun my/onskeliste-sorter ()
  "Sort all top-level headings in onskeliste.org by TODO state.
TODO items rise to the top; DONE/KILL sink to the bottom within
each category."
  (interactive)
  (find-file "~/org/onskeliste.org")
  (org-map-entries
   (lambda ()
     (org-sort-entries nil ?o))
   "LEVEL=1" 'file))

;; ── Dired: hide timestamped files in ~/org (DISABLED) ───────────
;; Commented out for now — roam notes live in notat/ and notat-jobb/, so
;; the root only has agenda + system files, which is manageable without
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

;; ── Keybindings under SPC n r (roam) ────────────────────────────
;; NB: Do NOT use "f" here — that is Doom's default org-roam-node-find.
;; "p" (person finder) and "F" (frist pointer) are free.
(map! :leader
      (:prefix ("n r" . "roam")
       :desc "Find person"   "p" #'my/roam-finn-person
       :desc "Frist -> jobb" "F" #'my/jobb-frist-peikar
       :desc "Bursdagar"     "B" #'my/bursdagar-generer))

;; ── Agenda views: work / private split ───────────────────────────
(after! org-agenda
  (setq org-agenda-custom-commands
        '(("w" "Work"
           ((agenda "" ((org-agenda-span 'day)))
            (tags-todo "jobb")))

          ("p" "Private"
           ((agenda "" ((org-agenda-span 'day)))
            (tags-todo "personleg|heimelab"))))))
