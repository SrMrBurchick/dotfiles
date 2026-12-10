;;; my-unreal.el --- Opt-in Unreal Engine project support -*- lexical-binding: t; -*-

(require 'my-projects)
(require 'my-lsp)

(defvar my/unreal-enabled-roots nil
  "Unreal projects enabled for this Emacs session.")

(defvar my/clangd-unreal-extra-args
  '("-j=6" "--clang-tidy=true" "--function-arg-placeholders=true")
  "Additional clangd arguments for enabled Unreal projects.")

(defun my/unreal-project-root (directory)
  "Find an Unreal project or engine root above DIRECTORY."
  (locate-dominating-file
   directory
   (lambda (dir)
     (or (directory-files dir nil "\\.uproject\\'" t 1)
         (file-exists-p (expand-file-name "Engine/Build/Build.version" dir))))))

(defun my/unreal-find-project (directory)
  "Recognize manually enabled Unreal roots outside version control."
  (when-let* ((root (my/project-explicit-root directory my/unreal-enabled-roots)))
    (cons 'transient root)))

(defun my/unreal-active-root (directory)
  "Return the enabled Unreal root for DIRECTORY's project."
  (when-let* ((root (my/project-explicit-root directory my/unreal-enabled-roots))
              (project (project-current nil directory))
              ((file-equal-p root (project-root project))))
    root))

(defun my/unreal-clangd-arguments (root)
  "Return the Unreal profile for an enabled clangd ROOT."
  (when (and (not (file-remote-p root))
             (seq-some (lambda (enabled) (file-equal-p enabled root))
                       my/unreal-enabled-roots))
    my/clangd-unreal-extra-args))

(defun my/unreal-search-exclusions (directory)
  "Return generated directory names for an enabled Unreal search DIRECTORY."
  (when (my/unreal-active-root directory)
    '("Binaries" "Intermediate" "Saved" "DerivedDataCache")))

(defun my/unreal-enable ()
  "Enable Unreal support for the current project until Emacs exits."
  (interactive)
  (when (file-remote-p default-directory) (user-error "Choose a local project"))
  (let* ((project (project-current nil))
         (root (file-name-as-directory
                (file-truename (or (and project (project-root project))
                                   (my/unreal-project-root default-directory)
                                   (read-directory-name "Unreal project root: " nil nil t))))))
    (unless (member root my/unreal-enabled-roots)
      (let ((sessions (my/clangd-project-sessions root)))
        (push root my/unreal-enabled-roots)
        (my/clangd-restart-sessions sessions)))
    (message "Unreal enabled for %s" root)))

(defun my/unreal-disable ()
  "Disable Unreal support for the current project."
  (interactive)
  (let* ((root (or (my/unreal-active-root default-directory)
                   (user-error "Unreal is disabled in this project")))
         (sessions (my/clangd-project-sessions root)))
    (setq my/unreal-enabled-roots (delete root my/unreal-enabled-roots))
    (my/clangd-restart-sessions sessions)
    (message "Unreal disabled for %s" root)))

(defun my/unreal-toggle ()
  "Toggle Unreal support for the current project."
  (interactive)
  (if (my/unreal-active-root default-directory)
      (my/unreal-disable)
    (my/unreal-enable)))

(defalias 'my/clangd-use-unreal-profile #'my/unreal-enable)
(defalias 'my/clangd-use-default-profile #'my/unreal-disable)

(add-hook 'project-find-functions #'my/unreal-find-project t)
(add-hook 'my/clangd-project-argument-functions #'my/unreal-clangd-arguments)
(with-eval-after-load 'my-cmake-debug
  (add-hook 'my/cmake-excluded-project-functions #'my/unreal-active-root))
(with-eval-after-load 'my-search
  (add-hook 'my/search-extra-exclusion-functions #'my/unreal-search-exclusions))

(provide 'my-unreal)
;;; my-unreal.el ends here
