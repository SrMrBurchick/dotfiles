;;; my-treemacs.el --- Project explorer, icons and Evil integration. -*- lexical-binding: t; -*-

;; Treemacs: Cyberdream explorer (JetBrainsMono Nerd Font icons).
;; Emacs automatically installs these packages from MELPA.
(use-package nerd-icons
  :custom (nerd-icons-font-family "JetBrainsMono NF"))

(use-package treemacs
  :defer t
  :custom
  (treemacs-width 42)
  (treemacs-width-is-initially-locked nil) ; Allow resizing with the mouse.
  (treemacs-collapse-dirs 3)              ; Shorten chains of single-child dirs.
  (treemacs-follow-after-init t)
  (treemacs-indentation 2)
  (treemacs-indent-guide-style 'line)
  (treemacs-show-hidden-files t)          ; Keep .gitignore visible; toggle with H.
  (treemacs-sorting 'alphabetic-asc)
  (treemacs-eldoc-display 'simple)        ; Show full path in echo area.
  (treemacs-no-png-images t)             ; Font icons, not fixed-size PNG images.
  (treemacs-silent-refresh t)
  (treemacs-silent-filewatch t)
  (treemacs-user-mode-line-format "  EXPLORER")
  :config
  ;; Follow files within the current Treemacs workspace.
  (treemacs-follow-mode 1)
  (treemacs-filewatch-mode 1)
  (treemacs-indent-guide-mode 1)
  (treemacs-fringe-indicator-mode 'only-when-focused)

  ;; Non-blocking Git decorations. Fall back if Python is unavailable.
  (when (executable-find "git")
    (treemacs-git-mode (if (executable-find "python3")
                          'deferred
                        'simple))))

;; Font-based file/folder icons, including src/Public/Private/build.
;; Loaded only after opening Treemacs; no extra font download necessary.
(use-package treemacs-nerd-icons
  :after treemacs
  :custom (treemacs-nerd-icons-icon-size 0.95)
  :config (treemacs-nerd-icons-config))

(use-package treemacs-evil
  :after (treemacs evil)
  :config
  ;; Toggle dotfiles without touching the project or file tree.
  (define-key evil-treemacs-state-map (kbd "H")
    #'treemacs-toggle-show-dotfiles))

(global-set-key (kbd "C-c t") #'treemacs)
(global-set-key (kbd "C-c T") #'treemacs-add-and-display-current-project-exclusively)
(global-set-key (kbd "C-c F") #'treemacs-find-file)

(provide 'my-treemacs)
;;; my-treemacs.el ends here
