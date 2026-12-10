;;; my-search.el --- Persistent project text search -*- lexical-binding: t; -*-

(require 'project)
(require 'seq)
(require 'subr-x)

(defvar deadgrep-project-root-function)
(defvar deadgrep--skip-if-vcs-ignore)
(declare-function deadgrep-directory "deadgrep" ())
(declare-function deadgrep-restart "deadgrep" ())
(declare-function deadgrep--visit-result "deadgrep" (open-fn))
(declare-function evil-local-set-key "evil-core" (state key def))

(defgroup my/search nil "Persistent text search." :group 'tools)

(defcustom my/search-side 'right
  "Side of the frame to use for Deadgrep results."
  :type '(choice (const left) (const right) (const top) (const bottom))
  :group 'my/search)

(defcustom my/search-width 0.35
  "Width in columns or fraction of the frame for left and right panels."
  :type '(choice integer float) :group 'my/search)

(defcustom my/search-height 0.33
  "Height in lines or fraction of the frame for top and bottom panels."
  :type '(choice integer float) :group 'my/search)

(defcustom my/search-excluded-directories
  '("build" "build-*" "cmake-build-*")
  "Directory name globs skipped by default below the search root."
  :type '(repeat string) :group 'my/search)

(defvar my/search-buffer nil "Most recently displayed search buffer.")
(defvar my/search-extra-exclusion-functions nil
  "Functions returning extra excluded directory names for a search directory.")
(defvar-local my/search-view nil "Saved point, window start and scroll offsets.")
(defvar-local my/search-globs nil "Additional ripgrep globs for this search.")
(defvar-local my/search-skip-generated t "Whether to skip generated directories.")
(put 'my/search-globs 'permanent-local t)
(put 'my/search-skip-generated 'permanent-local t)

(defun my/search-project-root ()
  "Return the current project root or the current directory."
  (if-let* ((project (project-current nil)))
      (project-root project)
    default-directory))

(defun my/search-display (buffer)
  "Show BUFFER in the dedicated search panel and select it."
  (let* ((visible (get-buffer-window buffer (selected-frame)))
         (window
          (or visible
              (display-buffer-in-side-window
               buffer `((side . ,my/search-side) (slot . 1)
                        (window-width . ,my/search-width)
                        (window-height . ,my/search-height))))))
    (setq my/search-buffer buffer)
    (select-window window)
    (when (and (not visible) my/search-view)
      (pcase-let ((`(,position ,start ,hscroll ,vscroll) my/search-view))
        (goto-char position)
        (set-window-start window start t)
        (set-window-hscroll window hscroll)
        (set-window-vscroll window vscroll t)))
    window))

(defun my/search-hide (&optional window)
  "Save the search view and hide WINDOW, leaving the search buffer alive."
  (interactive)
  (let ((window (or window (selected-window))))
    (with-current-buffer (window-buffer window)
      (setq my/search-view
            (list (window-point window) (window-start window)
                  (window-hscroll window) (window-vscroll window t))))
    (quit-window nil window)))

(defun my/search-toggle ()
  "Toggle the most recent search, or start one if none exists."
  (interactive)
  (if-let* ((window (and (buffer-live-p my/search-buffer)
                        (get-buffer-window my/search-buffer (selected-frame)))))
      (my/search-hide window)
    (if (buffer-live-p my/search-buffer)
        (my/search-display my/search-buffer)
      (my/search-new))))

(defun my/search-new (&optional choose-directory)
  "Start a search at the project root. With prefix, choose its directory."
  (interactive "P")
  (require 'deadgrep)
  (let* ((root (my/search-project-root))
         (directory (if choose-directory
                        (read-directory-name "Search directory: " root nil t)
                      root))
         (deadgrep-project-root-function (lambda () directory))
         (current-prefix-arg nil))
    (call-interactively #'deadgrep)))

(defun my/search-new-in-directory ()
  "Start a new search in a directory you choose."
  (interactive)
  (my/search-new t))

(defun my/search-current-command (command)
  "Show the current panel and invoke the Deadgrep COMMAND in it."
  (unless (buffer-live-p my/search-buffer)
    (user-error "No previous search. Start one with C-c s n"))
  (my/search-display my/search-buffer)
  (call-interactively command))

(defun my/search-change-directory ()
  "Change the current search directory and rerun the query."
  (interactive)
  (my/search-current-command #'deadgrep-directory))

(defun my/search-refresh ()
  "Refresh the most recent search."
  (interactive)
  (my/search-current-command #'deadgrep-restart))

(defun my/search-edit-globs ()
  "Edit the search's include and exclude globs. Prefix exclusions with !."
  (interactive)
  (setq my/search-globs
        (split-string-shell-command
         (read-string "Globs (e.g. *.cpp *.h !**/Tests/**): "
                      (mapconcat #'shell-quote-argument my/search-globs " "))))
  (deadgrep-restart))

(defun my/search-toggle-generated ()
  "Toggle generated-directory exclusions for this search."
  (interactive)
  (setq my/search-skip-generated (not my/search-skip-generated))
  (deadgrep-restart))

(defun my/search-arguments (arguments)
  "Add this panel's filters to Deadgrep's ripgrep ARGUMENTS."
  (let* ((options (seq-take-while (lambda (arg) (not (equal arg "--"))) arguments))
         (filters (mapcar (lambda (glob) (concat "--glob=" glob)) my/search-globs))
         (generated (when my/search-skip-generated
                      (mapcar (lambda (dir) (concat "--glob=!**/" dir "/**"))
                              (append my/search-excluded-directories
                                      (apply #'append
                                             (mapcar (lambda (fn)
                                                       (funcall fn default-directory))
                                                     my/search-extra-exclusion-functions)))))))
    (append options filters generated
            (when deadgrep--skip-if-vcs-ignore (list "--no-require-git"))
            (nthcdr (length options) arguments))))

(defun my/search-filter-heading ()
  "Show the panel's extra filters after the built-in Deadgrep controls."
  (let ((inhibit-read-only t)
        (start (point)))
    (insert (propertize "Globs (G): " 'face 'deadgrep-meta-face)
            (if my/search-globs (string-join my/search-globs " ") "none")
            "\n"
            (propertize "Skip generated (B): " 'face 'deadgrep-meta-face)
            (if my/search-skip-generated "yes" "no") "\n\n")
    (add-text-properties start (point) '(read-only t front-sticky t))))

(defun my/search-open-source (file)
  "Visit FILE in the most recently used main editor window."
  (let ((window (car (seq-sort-by
                      #'window-use-time #'>
                      (seq-remove (lambda (candidate)
                                    (or (window-dedicated-p candidate)
                                        (window-parameter candidate 'window-side)))
                                  (window-list nil 'no-minibuffer))))))
    (unless window (user-error "No available editor window"))
    ;; Set the buffer on the chosen window directly, bypassing display rules.
    (set-window-buffer window (find-file-noselect file))
    (select-window window)))

(defun my/search-open-result ()
  "Activate the control at point or open the result in the main editor."
  (interactive)
  (if-let* ((button (button-at (point))))
      (button-activate button)
    (deadgrep--visit-result #'my/search-open-source)))

(defconst my/search-panel-keys
  '(("j" . deadgrep-forward-match)
    ("k" . deadgrep-backward-match)
    ("RET" . my/search-open-result)
    ("o" . ignore)
    ("q" . my/search-hide)
    ("S" . deadgrep-search-term)
    ("D" . deadgrep-directory)
    ("r" . deadgrep-restart)
    ("T" . deadgrep-cycle-search-type)
    ("C" . deadgrep-cycle-search-case)
    ("F" . deadgrep-cycle-files)
    ("G" . my/search-edit-globs)
    ("B" . my/search-toggle-generated))
  "Keys available in the persistent search panel.")

(defun my/search-disable-line-numbers ()
  "Use the source line numbers shown by Deadgrep."
  (display-line-numbers-mode -1))

(defun my/search-evil-keys ()
  "Keep movement in the results and give the panel keys priority."
  (when (bound-and-true-p evil-mode)
    (dolist (entry my/search-panel-keys)
      (dolist (state '(normal motion))
        (evil-local-set-key state (kbd (car entry)) (cdr entry))))))

(use-package deadgrep
  :commands deadgrep
  :custom
  (deadgrep-display-buffer-function #'my/search-display)
  (deadgrep-project-root-function #'my/search-project-root)
  :config
  ;; Extend Deadgrep's command and heading without replacing its
  ;; process handling, result rendering or match navigation.
  (advice-add 'deadgrep--arguments :filter-return #'my/search-arguments)
  (advice-add 'deadgrep--write-heading :after #'my/search-filter-heading)
  ;; Reuse the same editor window for native visits and next-error.
  (advice-add 'deadgrep-visit-result :override #'my/search-open-result)
  (advice-add 'deadgrep-visit-result-other-window :override #'my/search-open-result)
  (dolist (entry my/search-panel-keys)
    (define-key deadgrep-mode-map (kbd (car entry)) (cdr entry)))
  (add-hook 'deadgrep-mode-hook #'my/search-evil-keys)
  (add-hook 'deadgrep-mode-hook #'my/search-disable-line-numbers)
  (add-hook 'deadgrep-edit-mode-hook #'my/search-disable-line-numbers))

(defvar-keymap my/search-map
  :doc "Persistent search shortcuts."
  "s" #'my/search-toggle
  "n" #'my/search-new
  "d" #'my/search-change-directory
  "r" #'my/search-refresh)

(global-set-key (kbd "C-c s") my/search-map)
(global-set-key (kbd "C-c C-s") #'my/search-new-in-directory)

(with-eval-after-load 'evil
  ;; Reuse a semicolon prefix if one is configured. Evil's default
  ;; character-find repeat moves to two semicolons.
  (unless (keymapp (keymap-lookup evil-normal-state-map ";"))
    (keymap-set evil-normal-state-map ";" (make-sparse-keymap))
    (keymap-set evil-normal-state-map "; ;" #'evil-repeat-find-char))
  (keymap-set evil-normal-state-map "; r" #'my/search-toggle))

(provide 'my-search)
;;; my-search.el ends here
