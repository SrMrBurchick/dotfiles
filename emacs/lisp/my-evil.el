;;; my-evil.el --- Evil modal editing, cursors, selection and comment commands. -*- lexical-binding: t; -*-

;; Evil
(use-package evil
             :init
             (setq evil-want-keybinding nil evil-want-C-u-scroll t
                   evil-want-C-i-jump t evil-undo-system 'undo-redo
                   evil-auto-indent t)
             :config (evil-mode 1))
(use-package evil-collection :after evil :config (evil-collection-init))
(setq evil-normal-state-cursor '(box "#5ef1ff")
      evil-insert-state-cursor '(bar "#5eff6c")
      evil-visual-state-cursor '(box "#ff5ef1")
      evil-replace-state-cursor '(hbar "#ff6e5e")
      evil-emacs-state-cursor '(box "#f1ff5e"))

(with-eval-after-load 'evil
  (evil-define-command my/evil-select-all ()
    "Select the entire buffer in Evil Visual mode."
    :keep-visual t
    (interactive)
    (unless (= (point-min) (point-max))
      (evil-visual-select
       (point-min)
       (point-max)
       'line)))

  (define-key evil-normal-state-map
    (kbd "C-a") #'my/evil-select-all))

;; Comment / Uncomment
(defun my/comment-line ()
  "Toggle comment on current line."
  (interactive)
  (comment-or-uncomment-region
   (line-beginning-position)
   (line-beginning-position 2)))

(defun my/comment-visual (beg end)
  "Toggle comment on selected region."
  (interactive "r")
  (comment-or-uncomment-region beg end)
  (evil-exit-visual-state))

(with-eval-after-load 'evil
  ;; Normal Mode
  (define-key evil-normal-state-map
    (kbd "g c") #'my/comment-line)

  ;; Visual Mode
  (define-key evil-visual-state-map
    (kbd "g C-a") #'evil-numbers/inc-at-pt-incremental)
  (define-key evil-visual-state-map
    (kbd "g c") #'my/comment-visual))

(provide 'my-evil)
;;; my-evil.el ends here
