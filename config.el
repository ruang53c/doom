;;; $DOOMDIR/config.el -*- lexical-binding: t; -*-

;; Place your private configuration here! Remember, you do not need to run 'doom
;; sync' after modifying this file!


;; Some functionality uses this to identify you, e.g. GPG configuration, email
;; clients, file templates and snippets. It is optional.
;; (setq user-full-name "John Doe"
;;       user-mail-address "john@doe.com")

;; Doom exposes five (optional) variables for controlling fonts in Doom:
;;
;; - `doom-font' -- the primary font to use
;; - `doom-variable-pitch-font' -- a non-monospace font (where applicable)
;; - `doom-big-font' -- used for `doom-big-font-mode'; use this for
;;   presentations or streaming.
;; - `doom-symbol-font' -- for symbols
;; - `doom-serif-font' -- for the `fixed-pitch-serif' face
;;
;; See 'C-h v doom-font' for documentation and more examples of what they
;; accept. For example:
;;
;;(setq doom-font (font-spec :family "Fira Code" :size 12 :weight 'semi-light)
;;      doom-variable-pitch-font (font-spec :family "Fira Sans" :size 13))
;;
;; If you or Emacs can't find your font, use 'M-x describe-font' to look them
;; up, `M-x eval-region' to execute elisp code, and 'M-x doom/reload-font' to
;; refresh your font settings. If Emacs still can't find your font, it likely
;; wasn't installed correctly. Font issues are rarely Doom issues!

;; There are two ways to load a theme. Both assume the theme is installed and
;; available. You can either set `doom-theme' or manually load a theme with the
;; `load-theme' function. This is the default:
(setq doom-theme 'doom-one)
(setq doom-font (font-spec :family "ComicCode Nerd Font" :size 15))

;; This determines the style of line numbers in effect. If set to `nil', line
;; numbers are disabled. For relative line numbers, set this to `relative'.
(setq display-line-numbers-type t)

;; If you use `org' and don't want your org files in the default location below,
;; change `org-directory'. It must be set before org loads!
;;(setq org-directory "~/org/")


;; Whenever you reconfigure a package, make sure to wrap your config in an
;; `with-eval-after-load' block, otherwise Doom's defaults may override your
;; settings. E.g.
;;
;;   (with-eval-after-load 'PACKAGE
;;     (setq x y))
;;
;; The exceptions to this rule:
;;
;;   - Setting file/directory variables (like `org-directory')
;;   - Setting variables which explicitly tell you to set them before their
;;     package is loaded (see 'C-h v VARIABLE' to look them up).
;;   - Setting doom variables (which start with 'doom-' or '+').
;;
;; Here are some additional functions/macros that will help you configure Doom.
;;
;; - `load!' for loading external *.el files relative to this one
;; - `add-load-path!' for adding directories to the `load-path', relative to
;;   this file. Emacs searches the `load-path' when you load packages with
;;   `require' or `use-package'.
;; - `map!' for binding new keys
;;
;; To get information about any of these functions/macros, move the cursor over
;; the highlighted symbol at press 'K' (non-evil users must press 'C-c c k').
;; This will open documentation for it, including demos of how they are used.
;; Alternatively, use `C-h o' to look up a symbol (functions, variables, faces,
;; etc).
;;
;; You can also try 'gd' (or 'C-c c d') to jump to their definition and see how
;; they are implemented.

;;; config.el -*- lexical-binding: t; -*-

;; ── Machine detection ────────────────────────────────────────────
;; Opt-in: set MY_MACHINE=work in WSL ~/.profile to activate work behavior.
;; Home machines: MY_MACHINE=home is set via emacs.nix sessionVariables.
;; Unknown machines default to home behavior (the safer assumption).
(defvar my/work-p (string= (or (getenv "MY_MACHINE") "") "work")
  "Non-nil on machines where MY_MACHINE=work is set in the environment.")

;; ── Basics ───────────────────────────────────────────────────────
(setq doom-theme 'doom-one
      display-line-numbers-type 'relative)

;; Norwegian conventions
(setq calendar-week-start-day 1)          ; weeks start Monday

;; ── Spelling: English + Norwegian simultaneously ─────────────────
(after! ispell
  (setq ispell-program-name "hunspell"
        ispell-dictionary "en_US,nb_NO,nn_NO")
  (ispell-set-spellchecker-params)
  (ispell-hunspell-add-multi-dic "en_US,nb_NO,nn_NO"))

;; ── pdf-tools: use Nix-built epdfinfo (home machines) ────────────
(after! pdf-tools
  (when-let ((epdfinfo (executable-find "epdfinfo")))
    (setq pdf-info-epdfinfo-program epdfinfo)))

;; ── EMMS + mpv ───────────────────────────────────────────────────
(use-package! emms
  :defer t
  :config
  (require 'emms-player-mpv)
  (setq emms-player-list '(emms-player-mpv)))

;; ── FreshRSS via elfeed-protocol (creds in ~/.authinfo.gpg) ──────
(after! elfeed
  (elfeed-protocol-enable)
  (setq elfeed-use-curl t
        elfeed-protocol-fever-update-unread-only t
        elfeed-feeds
        '(("fever+https://jonas@YOUR-FRESHRSS-HOST"
           :api-url "https://YOUR-FRESHRSS-HOST/api/fever.php"
           :use-authinfo t))))

;; ── Matrix ───────────────────────────────────────────────────────
(use-package! ement
  :commands ement-connect
  :config (setq ement-save-sessions t))

;; ── Org / second brain ───────────────────────────────────────────
(setq org-directory "~/org/")
(load! "+org")

(when my/work-p
  (load! "+work"))
