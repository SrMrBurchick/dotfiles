;;; init.el --- Unreal/C++ Emacs config -*- lexical-binding: t; -*-

(require 'package)
(setq package-archives '(("melpa" . "https://melpa.org/packages/")
                         ("gnu" . "https://elpa.gnu.org/packages/")
                         ("nongnu" . "https://elpa.nongnu.org/nongnu/")))
(package-initialize)
(unless package-archive-contents (package-refresh-contents))
(unless (package-installed-p 'use-package) (package-install 'use-package))
(require 'use-package)
(setq use-package-always-ensure t)

;; Core
(setq inhibit-startup-message t initial-scratch-message nil
      ring-bell-function #'ignore make-backup-files nil
      auto-save-default nil create-lockfiles nil use-dialog-box nil)
(setq-default indent-tabs-mode t tab-width 4 c-basic-offset 4)
(fset 'yes-or-no-p 'y-or-n-p)
(menu-bar-mode -1)
(tool-bar-mode -1)
(scroll-bar-mode -1)
(global-display-line-numbers-mode 1)
(column-number-mode 1)
(global-hl-line-mode 1)
(dolist (hook '(treemacs-mode-hook term-mode-hook shell-mode-hook eshell-mode-hook))
  (add-hook hook (lambda () (display-line-numbers-mode -1))))

;; UI
(defun my/apply-font ()
  (when (and (display-graphic-p)
             (find-font (font-spec :name "JetBrainsMono NF")))
    (set-face-attribute 'default nil :family "JetBrainsMono NF"
                        :height 140 :weight 'semi-bold)))
(add-hook 'after-init-hook #'my/apply-font)
(add-hook 'server-after-make-frame-hook #'my/apply-font)

(defun my/apply-transparency ()
  (when (display-graphic-p)
    (set-frame-parameter nil 'alpha-background 85)
    (add-to-list 'default-frame-alist '(alpha-background . 85))))
(add-hook 'after-init-hook #'my/apply-transparency)
(set-fringe-mode 4)

;; Do not render visible TAB markers, arrows or trailing-whitespace marks.
;; A literal TAB displays as ordinary indentation of width 4.
(setq whitespace-style nil)
(global-whitespace-mode -1)

;; Cyberdream-inspired theme
(deftheme config-cyberdream "Cyberdream-inspired dark theme.")
(let ((bg "#16181a") (bg-alt "#1e2124") (fg "#ffffff")
      (grey "#7b8496") (blue "#5ea1ff") (green "#5eff6c")
      (cyan "#5ef1ff") (red "#ff6e5e") (yellow "#f1ff5e")
      (magenta "#ff5ef1") (orange "#ffbd5e") (purple "#bd5eff"))
  (custom-theme-set-faces
   'config-cyberdream
   `(default ((t (:background ,bg :foreground ,fg))))
   `(cursor ((t (:background ,cyan))))
   `(fringe ((t (:background ,bg :foreground ,grey))))
   `(region ((t (:background ,bg-alt))))
   `(highlight ((t (:background ,bg-alt))))
   `(hl-line ((t (:background ,bg-alt))))
   `(minibuffer-prompt ((t (:foreground ,cyan :weight bold))))
   `(mode-line ((t (:background ,bg-alt :foreground ,fg :box nil))))
   `(mode-line-inactive ((t (:background ,bg :foreground ,grey :box nil))))
   `(line-number ((t (:background ,bg :foreground ,grey))))
   `(line-number-current-line ((t (:background ,bg-alt :foreground ,fg :weight bold))))
   `(font-lock-builtin-face ((t (:foreground ,cyan))))
   `(font-lock-comment-face ((t (:foreground ,grey :slant italic))))
   `(font-lock-constant-face ((t (:foreground ,purple))))
   `(font-lock-function-name-face ((t (:foreground ,blue))))
   `(font-lock-keyword-face ((t (:foreground ,magenta :weight bold))))
   `(font-lock-string-face ((t (:foreground ,green))))
   `(font-lock-type-face ((t (:foreground ,yellow))))
   `(font-lock-variable-name-face ((t (:foreground ,fg))))
   `(font-lock-warning-face ((t (:foreground ,red :weight bold))))
   `(error ((t (:foreground ,red :weight bold))))
   `(warning ((t (:foreground ,orange :weight bold))))
   `(success ((t (:foreground ,green :weight bold))))))
(provide-theme 'config-cyberdream)
(enable-theme 'config-cyberdream)

;; Evil
(use-package evil
  :init
  (setq evil-want-keybinding nil evil-want-C-u-scroll t
        evil-want-C-i-jump t evil-undo-system 'undo-redo
        evil-auto-indent nil)
  :config (evil-mode 1))
(use-package evil-collection :after evil :config (evil-collection-init))
(setq evil-normal-state-cursor '(box "#5ef1ff")
      evil-insert-state-cursor '(bar "#5eff6c")
      evil-visual-state-cursor '(box "#ff5ef1")
      evil-replace-state-cursor '(hbar "#ff6e5e")
      evil-emacs-state-cursor '(box "#f1ff5e"))

;; Completion: automatic Corfu popup, Enter accepts selected item.
;; C-SPC can still manually show candidates but does NOT confirm a popup.
(defun my/completion-manual-trigger ()
  "Open completion manually; do not accept an already-open popup."
  (interactive)
  (unless (bound-and-true-p completion-in-region-mode)
    (completion-at-point)))

(defun my/completion-or-newline ()
  "Accept selected Corfu completion, or insert a plain newline."
  (interactive)
  (if (and (bound-and-true-p corfu-mode)
           (bound-and-true-p completion-in-region-mode))
      (corfu-insert)
    (newline)))

(use-package corfu
  :custom
  (corfu-auto t)
  (corfu-auto-delay 0.25)
  (corfu-auto-prefix 2)
  (corfu-cycle t)
  (corfu-preselect 'first)
  (corfu-preview-current nil)
  :init
  (global-corfu-mode)
  :bind (:map corfu-map
              ;; TAB always inserts a literal TAB, never completes.
              ("TAB" . my/cpp-insert-literal-tab) ([tab] . my/cpp-insert-literal-tab)
              ("S-TAB" . corfu-previous) ([backtab] . corfu-previous)
              ("RET" . corfu-insert) ([return] . corfu-insert)))
(global-set-key (kbd "C-SPC") #'my/completion-manual-trigger)
(use-package cape :init (add-to-list 'completion-at-point-functions #'cape-file))
(use-package orderless
  :custom (completion-styles '(orderless basic))
  (completion-category-defaults nil)
  (completion-category-overrides '((file (styles partial-completion)))))
(use-package vertico :init (vertico-mode))
(use-package marginalia :init (marginalia-mode))
(use-package consult)

;; Projects / Unreal project detection
(require 'project)
(defun my/unreal-project-root (dir)
  (when (directory-files dir nil "\\.uproject\\'") dir))
(defun my/project-try-unreal (dir)
  (let ((root (locate-dominating-file dir #'my/unreal-project-root)))
    (when root (cons 'transient root))))
(add-hook 'project-find-functions #'my/project-try-unreal)

;; Treemacs
(use-package treemacs
  :defer t
  :custom (treemacs-width 35) (treemacs-follow-after-init t)
  :config (treemacs-follow-mode 1) (treemacs-filewatch-mode 1))
(use-package treemacs-evil :after (treemacs evil))
(global-set-key (kbd "C-c t") #'treemacs)

;; C/C++: explicit literal TAB and newline, no automatic reformatting.
;; clang-format is intentionally not enabled.
(defun my/cpp-insert-literal-tab ()
  "Insert exactly one TAB character (ASCII 9), never indentation spaces."
  (interactive)
  (insert "\t"))

(defun my/cpp-disable-auto-indent ()
  (setq-local tab-width 4
              indent-tabs-mode t
              c-basic-offset 4
              electric-indent-inhibit t
              evil-auto-indent nil)
  (electric-indent-local-mode -1)
  (auto-fill-mode -1)
  (when (derived-mode-p 'c-mode 'c++-mode)
    (setq-local c-electric-flag nil))
  ;; Both keyboard representations of Tab and Enter.
  (local-set-key (kbd "TAB") #'my/cpp-insert-literal-tab)
  (local-set-key (kbd "<tab>") #'my/cpp-insert-literal-tab)
  (local-set-key (kbd "RET") #'newline)
  (local-set-key (kbd "<return>") #'newline))

(dolist (hook '(c-mode-hook c++-mode-hook c-ts-mode-hook c++-ts-mode-hook))
  (add-hook hook #'my/cpp-disable-auto-indent))

;; Evil Insert: Enter confirms Corfu if active, otherwise plain newline.
;; Keep existing literal TAB behavior.
(with-eval-after-load 'evil
  (define-key evil-insert-state-map (kbd "RET") #'my/completion-or-newline)
  (define-key evil-insert-state-map (kbd "<return>") #'my/completion-or-newline)
  (define-key evil-insert-state-map (kbd "TAB") #'my/cpp-insert-literal-tab)
  (define-key evil-insert-state-map (kbd "<tab>") #'my/cpp-insert-literal-tab))

;; Eglot + clangd 23.x
;; Prevent clangd from rewriting braces/indentation while typing.
(use-package eglot
  :ensure nil
  :hook ((c-mode . eglot-ensure)
         (c++-mode . eglot-ensure)
         (c-ts-mode . eglot-ensure)
         (c++-ts-mode . eglot-ensure))
  :config
  ;; This runs after Eglot is loaded, when the variable is defined.
  ;; clangd keeps navigation/references but cannot rewrite code on typing.
  (setq eglot-ignored-server-capabilities
        '(:documentOnTypeFormattingProvider
          :documentFormattingProvider
          :documentRangeFormattingProvider))
  (add-to-list 'eglot-server-programs
               '((c-mode c++-mode c-ts-mode c++-ts-mode)
                 . ("clangd" "-j=12" "--background-index"
                    "--clang-tidy=false" "--completion-style=detailed"
                    "--header-insertion=never" "--log=error"
                    "--function-arg-placeholders=true")))
  (setq eglot-autoshutdown t
        eglot-events-buffer-size 0))

(defun my/find-references () (interactive) (call-interactively #'xref-find-references))
(defun my/find-definition () (interactive) (call-interactively #'xref-find-definitions))
(defun my/rename-symbol () (interactive) (call-interactively #'eglot-rename))
(add-hook 'eglot-managed-mode-hook
          (lambda ()
            (when (derived-mode-p 'c++-mode 'c++-ts-mode)
              (eglot-inlay-hints-mode 1))))
;; Nyan
(use-package nyan-mode :config (nyan-mode 1) (nyan-start-animation))

;; Window navigation (Evil Normal Mode)
(windmove-default-keybindings)
(with-eval-after-load 'evil
  (define-key evil-normal-state-map (kbd "C-h") #'windmove-left)
  (define-key evil-normal-state-map (kbd "C-j") #'windmove-down)
  (define-key evil-normal-state-map (kbd "C-k") #'windmove-up)
  (define-key evil-normal-state-map (kbd "C-l") #'windmove-right)
  ;; Turn 's' into a prefix for splits (replaces Evil's 's' substitute).
  (define-key evil-normal-state-map (kbd "s") (make-sparse-keymap))
  (define-key evil-normal-state-map (kbd "ss") #'split-window-below)
  (define-key evil-normal-state-map (kbd "sv") #'split-window-right)
  ;; Space selects the next window. Renaming remains available via C-c n.
  (define-key evil-normal-state-map (kbd "SPC") #'other-window))

(with-eval-after-load 'treemacs-evil
  (define-key evil-treemacs-state-map
    (kbd "SPC") #'other-window))

;; Ctrl+F: True-Zen-like current-buffer toggle
(defvar my/zen-window-configuration nil)
(defun my/toggle-zen-buffer ()
  (interactive)
  (if my/zen-window-configuration
      (progn
        (set-window-configuration my/zen-window-configuration)
        (setq my/zen-window-configuration nil))
    (setq my/zen-window-configuration (current-window-configuration))
    (delete-other-windows)))
(global-set-key (kbd "C-f") #'my/toggle-zen-buffer)

(defun my/ripgrep-anywhere ()
  (interactive)
  (consult-ripgrep (read-directory-name "Search in: ")))

(global-set-key (kbd "C-c C-s") #'my/ripgrep-anywhere)

;; Keybindings
(global-set-key (kbd "C-c p") #'project-switch-project)
(global-set-key (kbd "C-c f") #'project-find-file)
; (global-set-key (kbd "C-c s") #'consult-ripgrep)
(global-set-key (kbd "C-c b") #'consult-buffer)
(global-set-key (kbd "C-c r") #'my/find-references)
(global-set-key (kbd "C-c d") #'my/find-definition)
(global-set-key (kbd "C-c n") #'my/rename-symbol)
(with-eval-after-load 'evil
  (define-key evil-normal-state-map (kbd "gr") #'my/find-references)
  (define-key evil-normal-state-map (kbd "gd") #'my/find-definition))

(setq default-frame-alist
      '((alpha . 90)))

(add-hook 'after-init-hook
          (lambda ()
            (set-frame-parameter nil 'alpha 90)))

;; Startup project list
(defun my/startup-projects ()
  (when (and (not (buffer-file-name)) (not (daemonp)))
    (let ((buffer (get-buffer-create "*Projects*")))
      (with-current-buffer buffer
        (erase-buffer)
        (insert "Projects\n\n")
        (dolist (project (project-known-project-roots))
          (insert-button project
                         'action (lambda (button) (dired (button-label button)))
                         'follow-link t)
          (insert "\n"))
        (goto-char (point-min))
        (special-mode))
      (switch-to-buffer buffer))))
(add-hook 'emacs-startup-hook #'my/startup-projects)

(show-paren-mode 1)
(electric-pair-mode 1)
(global-auto-revert-mode 1)
(setq xref-search-program 'ripgrep)

(provide 'init)
;;; init.el ends here
