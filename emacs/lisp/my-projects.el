;;; my-projects.el --- project.el, Unreal roots and startup project list. -*- lexical-binding: t; -*-

;; Projects: project.el works with Git, manually registered folders, .uproject.
;; Unreal detection is ONLY for project roots, not for clangd profiles.
(require 'project)
(require 'subr-x)
;; (add-to-list 'project-vc-extra-root-markers
;;              ".project-root")

(defun my/unreal-project-root (dir)
  (when (directory-files dir nil "\\.uproject\\'") dir))

(defun my/project-try-unreal (dir)
  (and-let* ((root (locate-dominating-file dir #'my/unreal-project-root)))
            (cons 'transient root)))

(defun my/project-try-registered (dir)
  "Make manually remembered non-Git folders valid project.el projects."
  (let ((best nil)
        (dir (file-name-as-directory (expand-file-name dir))))
    (dolist (root (project-known-project-roots))
      (let ((root (file-name-as-directory (expand-file-name root))))
        (when (and (file-in-directory-p dir root)
                   (> (length root) (length (or best ""))))
          (setq best root))))
    (when best (cons 'transient best))))

;; Git projects retain their built-in project.el discovery.
(add-hook 'project-find-functions #'my/project-try-unreal t)
(add-hook 'project-find-functions #'my/project-try-registered t)

;; Choosing a project immediately offers files to open (not an extra menu).
(setq project-switch-commands #'project-find-file)

(defun my/project-add ()
  "Register any directory as a project, including non-Git directories."
  (interactive)
  (let ((root (file-name-as-directory
                (expand-file-name (read-directory-name "New project root: ")))))
    (project-remember-project (cons 'transient root))
    (project-switch-project root)))

;; Start screen: clickable remembered projects.  C-c a registers new roots.
(defun my/startup-projects ()
  (when (and (not (buffer-file-name)) (not (daemonp)))
    (let ((buffer (get-buffer-create "*Projects*")))
      (with-current-buffer buffer
                           (let ((inhibit-read-only t))
                             (erase-buffer)
                             (insert "Projects (click or RET to choose a project's file)\n")
                             (insert "Add a project: C-c a    Switch: C-c p\n\n")
                             (dolist (root (project-known-project-roots))
                               (insert-button
                                 (abbreviate-file-name root)
                                 'action (lambda (button)
                                           (project-switch-project (button-get button 'my-project-root)))
                                 'my-project-root root
                                 'follow-link t)
                               (insert "\n"))
                             (goto-char (point-min))
                             (special-mode)))
      (switch-to-buffer buffer))))
(add-hook 'emacs-startup-hook #'my/startup-projects)

(provide 'my-projects)
;;; my-projects.el ends here
