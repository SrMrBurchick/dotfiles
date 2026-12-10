;;; my-core.el --- Basic editor behavior, line numbers, indentation defaults and auto-revert. -*- lexical-binding: t; -*-

;; Core
(setq inhibit-startup-message t initial-scratch-message nil
      ring-bell-function #'ignore make-backup-files nil
      auto-save-default nil create-lockfiles nil use-dialog-box nil)
(setq-default indent-tabs-mode t tab-width 4 c-basic-offset 4)
;; Emacs handles indentation, never clang-format.
(electric-indent-mode 1)
(setq read-process-output-max (* 1024 1024))
(setq use-short-answers t)
(menu-bar-mode -1)
(tool-bar-mode -1)
(when (fboundp 'scroll-bar-mode)
  (scroll-bar-mode -1))
(global-display-line-numbers-mode 1)
(column-number-mode 1)
(global-hl-line-mode 1)
;; Always display absolute line numbers.
(setq-default display-line-numbers-type t)
(global-display-line-numbers-mode 1)

;; Disable line numbers only in Treemacs.
(add-hook 'treemacs-mode-hook
          (lambda ()
            (display-line-numbers-mode -1)))

(show-paren-mode 1)
(electric-pair-mode 1)
(global-auto-revert-mode 1)
(setq xref-search-program 'ripgrep)

(provide 'my-core)
;;; my-core.el ends here
