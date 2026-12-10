;;; my-projects.el --- project.el and startup project list. -*- lexical-binding: t; -*-

(require 'project)
(require 'subr-x)

(defun my/project-explicit-root (directory roots)
  "Return the most specific root containing DIRECTORY from ROOTS."
  (unless (file-remote-p directory)
    (let (best)
      (dolist (root roots best)
        (when (and (> (length root) (length best))
                   (file-in-directory-p directory root))
          (setq best root))))))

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
