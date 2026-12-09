;;; my-completion.el --- Corfu, Cape, Orderless, Vertico, Marginalia and Consult. -*- lexical-binding: t; -*-

;; Completion: Enter accepts Corfu candidate or indents a new line.
(defun my/completion-manual-trigger ()
  "Open completion manually, without accepting an existing popup."
  (interactive)
  (unless (bound-and-true-p completion-in-region-mode)
    (completion-at-point)))

(defun my/completion-or-newline ()
  "Accept an active Corfu completion, otherwise newline + Emacs indentation."
  (interactive)
  (if (and (bound-and-true-p corfu-mode)
           (bound-and-true-p completion-in-region-mode))
    (corfu-insert)
    (newline-and-indent)))

(defun my/ensure-corfu-in-code ()
  (when (derived-mode-p 'prog-mode)
    (corfu-mode 1)))

(use-package corfu
             :custom
             (corfu-auto t)
             (corfu-auto-delay 0.25)
             (corfu-auto-prefix 2)
             (corfu-cycle t)
             (corfu-preselect 'first)
             (corfu-preview-current nil)
             :init (global-corfu-mode)
             :hook ((prog-mode . my/ensure-corfu-in-code)
                    (eglot-managed-mode . my/ensure-corfu-in-code)
                    (lsp-completion-mode . my/ensure-corfu-in-code))
             :bind (:map corfu-map
                         ;; TAB indents instead of confirming completion.
                         ("TAB" . corfu-next)
                         ([tab] . corfu-next)
                         ("S-TAB" . corfu-previous)
                         ([backtab] . corfu-previous)
                         ("RET" . corfu-insert)
                         ([return] . corfu-insert)))
(global-set-key (kbd "C-SPC") #'my/completion-manual-trigger)
(use-package cape :init (add-to-list 'completion-at-point-functions #'cape-file))
(use-package orderless
             :custom (completion-styles '(orderless basic))
             (completion-category-defaults nil)
             (completion-category-overrides '((file (styles partial-completion)))))
(use-package vertico :init (vertico-mode))
(use-package marginalia :init (marginalia-mode))
(use-package consult)

(provide 'my-completion)
;;; my-completion.el ends here
