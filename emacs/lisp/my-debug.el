;;; my-debug.el --- Dape debugging commands and breakpoint appearance. -*- lexical-binding: t; -*-

;; DAP
(defun my/cmake-install-integration ()
  "Install the CMake integration revision used by this configuration."
  (interactive)
  (require 'package-vc)
  (package-vc-install
   '(cmake-integration :url "https://github.com/darcamo/cmake-integration.git")
   "bb766cb487fd7618ad2ca980a6ecc3074aefe971"))

(autoload 'my/cmake-project-root "my-cmake-debug")
(autoload 'my/cmake-operation "my-cmake-debug")
(autoload 'my/cmake-select-debug-target "my-cmake-debug" nil t)
(autoload 'my/cmake-set-program-arguments "my-cmake-debug" nil t)
(autoload 'my/cmake-select-preset "my-cmake-debug" nil t)
(autoload 'my/cmake-configure "my-cmake-debug" nil t)
(autoload 'my/cmake-build "my-cmake-debug" nil t)
(autoload 'my/cmake-run "my-cmake-debug" nil t)

(declare-function my/cmake-close-debug-terminal "my-cmake-debug")
(declare-function dape--info-get-buffer-create "dape" (mode &optional index))
(declare-function dape--live-connection "dape" (type &optional nowarn require-selected))

(defun my/dape-start-or-continue ()
  "Start debugging or continue the active Dape session."
  (interactive)
  (if (bound-and-true-p dape-active-mode)
      (call-interactively #'dape-continue)
    (if-let* (((not current-prefix-arg))
              ((derived-mode-p 'c-mode 'c++-mode 'c-ts-mode 'c++-ts-mode
                               'cmake-mode 'cmake-ts-mode))
              (root (my/cmake-project-root)))
        (my/cmake-operation 'debug root)
      (call-interactively #'dape))))

(defun my/dape-stop ()
  "Stop Dape and close the terminal used by the CMake debug session."
  (interactive)
  (dape-quit)
  (when (featurep 'my-cmake-debug)
    (my/cmake-close-debug-terminal)))

(defun my/dape-show-breakpoints ()
  "List breakpoints in the Dape console."
  (interactive)
  (dape-repl)
  (dape-repl-breakpoints))

(defun my/dape-show-stack-on-stop ()
  "Reveal Dape's stack buffer without taking focus from the source."
  ;; Dape updates visible info buffers after fetching frames for this stop.
  (display-buffer (dape--info-get-buffer-create 'dape-info-stack-mode)))

(defun my/debug-call-stack ()
  "Open and focus the active Dape session's Call Stack."
  (interactive)
  (unless (and (featurep 'dape) (dape--live-connection 'parent t))
    (user-error "No active Dape session. Start or attach to a debugger first"))
  (pop-to-buffer (dape--info-get-buffer-create 'dape-info-stack-mode))
  (revert-buffer))

(defun my/dape-hide-panels ()
  "Hide debugger windows after the final debug connection closes."
  (unless (or (bound-and-true-p dape-active-mode)
              (bound-and-true-p dape--connections))
    (dolist (buffer (buffer-list))
      (with-current-buffer buffer
        (when (derived-mode-p 'dape-info-parent-mode 'dape-repl-mode)
          (delete-windows-on buffer))))))

(use-package dape
  :ensure t
  :bind (("<f5>" . my/dape-start-or-continue)
         ("<S-f5>" . my/dape-stop)
         ("<C-S-f5>" . dape-restart)
         ("<f6>" . dape-pause)
         ("<f9>" . dape-breakpoint-toggle)
         ("<f10>" . dape-next)
         ("<f11>" . dape-step-in)
         ("<S-f11>" . dape-step-out)
         ("C-c D" . dape)
         ("C-c M-d t" . my/cmake-select-debug-target)
         ("C-c M-d a" . my/cmake-set-program-arguments)
         ("C-c M-d b" . my/dape-show-breakpoints)
         ("C-c M-d r" . dape-repl)
         ("C-c M-d s" . my/debug-call-stack)
         ("C-c M-d i" . dape-info)
         ("C-c M-d w" . dape-watch-dwim)
         ("C-c M-d e" . dape-evaluate-expression)
         ("C-c M-c p" . my/cmake-select-preset)
         ("C-c M-c c" . my/cmake-configure)
         ("C-c M-c b" . my/cmake-build)
         ("C-c M-c r" . my/cmake-run))
  :custom
  (dape-buffer-window-arrangement 'right)
  ;; Used in terminal Emacs (GUI Emacs draws a fringe bitmap instead).
  (dape-breakpoint-margin-string "●")
  :commands dape-continue dape-quit dape-repl dape-repl-breakpoints
  :hook ((dape-active-mode . my/dape-hide-panels)
         (dape-stopped . my/dape-show-stack-on-stop))
  :config
  (add-to-list 'display-buffer-alist
               '("^\\*dape-info Stack\\*$"
                 (display-buffer-reuse-window display-buffer-in-side-window)
                 (side . bottom)
                 (slot . 1)))
  ;; Allow mouse clicks in the fringe to toggle breakpoints.
  (dape-breakpoint-global-mode 1)
  ;; Cyberdream: a saturated red breakpoint, not the faint keyword-purple.
  (set-face-attribute 'dape-breakpoint-face nil
                      :foreground "#ff4d67" :weight 'bold)
  ;; Highlight the *currently executing* line while execution is paused.
  (set-face-attribute 'dape-source-line-face nil
                      :background "#264451" :extend t))

(provide 'my-debug)
;;; my-debug.el ends here
