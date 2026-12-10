;;; my-ui.el --- Font, transparency, fringes, whitespace and modeline decoration. -*- lexical-binding: t; -*-

;; UI
(defun my/apply-font ()
  (when (and (display-graphic-p)
             (find-font (font-spec :name "JetBrainsMono NF")))
    (set-face-attribute 'default nil :family "JetBrainsMono NF"
                        :height 160 :weight 'semi-bold)))
(add-hook 'after-init-hook #'my/apply-font)
(add-hook 'server-after-make-frame-hook #'my/apply-font)
(add-hook 'treemacs-mode-hook
          (lambda ()
            (setq-local truncate-lines t)
            (visual-line-mode -1)))

(defun my/apply-transparency ()
  (when (display-graphic-p)
    (set-frame-parameter nil 'alpha-background 85)
    (add-to-list 'default-frame-alist '(alpha-background . 85))))
(add-hook 'after-init-hook #'my/apply-transparency)
(when (fboundp 'set-fringe-mode)
  (set-fringe-mode '(16 . 8)))

;; Do not render visible TAB markers, arrows or trailing-whitespace marks.
;; A literal TAB displays as ordinary indentation of width 4.
(setq whitespace-style nil)
(global-whitespace-mode -1)

;; Nyan
(use-package nyan-mode :config (nyan-mode 1) (nyan-start-animation))

; (setq default-frame-alist
;       '((alpha . 90)))
;
; (add-hook 'after-init-hook
;           (lambda ()
;             (set-frame-parameter nil 'alpha 90)))

(provide 'my-ui)
;;; my-ui.el ends here
