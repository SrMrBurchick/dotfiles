;;; my-editing.el --- Tab, newline and source indentation behavior. -*- lexical-binding: t; -*-

;; Native auto-indent with hard tabs where possible.  No clang-format.
(defun my/code-indent-settings ()
  "Use Emacs indentation for C/C++ and Rust, without LSP formatting."
  (setq-local tab-width 4
              indent-tabs-mode t
              c-basic-offset 4
              c-ts-mode-indent-offset 4
              evil-auto-indent t)
  (electric-indent-local-mode 1))

(dolist (hook '(c-mode-hook c++-mode-hook c-ts-mode-hook
                            c++-ts-mode-hook rust-mode-hook rust-ts-mode-hook))
  (add-hook hook #'my/code-indent-settings))

(defun my/tab-or-corfu-next ()
  "Select next completion or indent the current line."
  (interactive)
  (if (and (bound-and-true-p corfu-mode)
           (bound-and-true-p completion-in-region-mode))
      (corfu-next)
    (indent-for-tab-command)))

;; Disable automatic line wrapping.
(setq-default truncate-lines t)

;; Disable visual word wrapping.
(global-visual-line-mode -1)

;; Disable automatic insertion of line breaks.
(add-hook 'text-mode-hook #'turn-off-auto-fill)
(add-hook 'prog-mode-hook #'turn-off-auto-fill)

;; Evil insert should respect Emacs indentation instead of raw TAB/newline.
(with-eval-after-load 'evil
                      (define-key evil-insert-state-map (kbd "RET") #'my/completion-or-newline)
                      (define-key evil-insert-state-map (kbd "<return>") #'my/completion-or-newline)
                      (define-key evil-insert-state-map (kbd "TAB") #'my/tab-or-corfu-next)
                      (define-key evil-insert-state-map (kbd "<tab>") #'my/tab-or-corfu-next))

(provide 'my-editing)
;;; my-editing.el ends here

