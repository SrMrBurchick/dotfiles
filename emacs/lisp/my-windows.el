;;; my-windows.el --- Window navigation, splits and Zen toggle. -*- lexical-binding: t; -*-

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

;; Ctrl+F: True-Zen-like buffer toggle, tracked separately per frame.
(defun my/toggle-zen-buffer ()
  (interactive)
  (let ((saved (frame-parameter nil 'my/zen-config)))
    (if saved
      (progn
        (set-frame-parameter nil 'my/zen-config nil)
        (set-window-configuration saved))
      (set-frame-parameter nil 'my/zen-config (current-window-configuration))
      (delete-other-windows))))
(global-set-key (kbd "C-f") #'my/toggle-zen-buffer)

(provide 'my-windows)
;;; my-windows.el ends here
