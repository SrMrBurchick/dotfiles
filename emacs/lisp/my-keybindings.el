;;; my-keybindings.el --- Shared/global navigation, project and search keybindings. -*- lexical-binding: t; -*-

;; Keybindings
(global-set-key (kbd "C-c p") #'project-switch-project)
(global-set-key (kbd "C-c a") #'my/project-add)
(global-set-key (kbd "C-c f") #'project-find-file)
(global-set-key (kbd "C-c l") #'consult-line)
(global-set-key (kbd "C-c b") #'consult-buffer)
(global-set-key (kbd "C-c r") #'my/find-references)
(global-set-key (kbd "C-c d") #'my/find-definition)
(global-set-key (kbd "C-c n") #'my/rename-symbol)
(with-eval-after-load 'evil
                      (define-key evil-normal-state-map (kbd "gr") #'my/find-references)
                      (define-key evil-normal-state-map (kbd "gd") #'my/find-definition))

(provide 'my-keybindings)
;;; my-keybindings.el ends here
