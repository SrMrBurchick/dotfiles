;;; my-stm32.el --- Opt-in STM32 project support -*- lexical-binding: t; -*-

(require 'my-projects)
(require 'my-lsp)
(require 'compile)

(defgroup my/stm32 nil "STM32 development tools." :group 'tools)

(defcustom my/stm32-c-compiler nil
  "C compiler path override, or nil to find arm-none-eabi-gcc on PATH."
  :type '(choice (const nil) file) :group 'my/stm32)

(defcustom my/stm32-c++-compiler nil
  "C++ compiler path override, or nil to find arm-none-eabi-g++ on PATH."
  :type '(choice (const nil) file) :group 'my/stm32)

(defcustom my/stm32-debugger nil
  "Debugger executable or nil to look up arm-none-eabi-gdb and gdb-multiarch."
  :type '(choice (const nil) string) :group 'my/stm32)

(defcustom my/stm32-elf nil
  "Firmware ELF path, relative to the project root or absolute."
  :type '(choice (const nil) file) :group 'my/stm32)

(defcustom my/stm32-gdb-host "localhost"
  "Host running the external GDB server."
  :type 'string :group 'my/stm32)

(defcustom my/stm32-gdb-port 3333
  "Port of the external GDB server."
  :type 'integer :group 'my/stm32)

(defvar my/stm32-projects nil
  "Session-local alist from opted-in project roots to clangd driver paths.")

(defun my/stm32-find-project (directory)
  "Recognize manually enabled STM32 roots outside version control."
  (when-let* ((root (my/project-explicit-root directory (mapcar #'car my/stm32-projects))))
    (cons 'transient root)))

(defun my/stm32-active-root (directory)
  "Return the enabled STM32 root for DIRECTORY's project."
  (when-let* ((root (my/project-explicit-root directory (mapcar #'car my/stm32-projects)))
              (project (project-current nil directory))
              ((file-equal-p root (project-root project))))
    root))

(defun my/stm32-driver-paths (override executable)
  "Return allowed paths for OVERRIDE or PATH-discovered EXECUTABLE."
  (let ((path (if override (expand-file-name override) (executable-find executable))))
    (when path
      (unless (and (file-executable-p path) (file-regular-p path))
        (user-error "STM32 compiler is not executable: %s" path))
      (let ((paths (delete-dups (list path (file-truename path)))))
        (dolist (driver paths)
          ;; clangd treats the allowlist as comma-separated glob patterns.
          (when (seq-intersection driver ",*?[]{}\\\\\n\r")
            (user-error "Unsupported character in STM32 compiler path: %s" driver)))
        paths))))

(defun my/stm32-clangd-arguments (root)
  "Return the clangd compiler allowlist for an enabled STM32 ROOT."
  (when-let* (((not (file-remote-p root)))
              (entry (seq-find (lambda (item) (file-equal-p (car item) root))
                              my/stm32-projects))
              (drivers (cdr entry)))
    (list (concat "--query-driver=" (string-join drivers ",")))))

(defun my/stm32-enable ()
  "Enable STM32 support for the current project until Emacs exits."
  (interactive)
  (when (file-remote-p default-directory) (user-error "Choose a local project"))
  (let* ((project (project-current nil))
         (root (file-name-as-directory
                (file-truename (if project (project-root project)
                                 (read-directory-name "STM32 project root: " nil nil t)))))
         (drivers (delete-dups
                   (append (my/stm32-driver-paths my/stm32-c-compiler "arm-none-eabi-gcc")
                           (my/stm32-driver-paths my/stm32-c++-compiler "arm-none-eabi-g++"))))
         (sessions (my/clangd-project-sessions root)))
    (setf (alist-get root my/stm32-projects nil nil #'equal) drivers)
    (my/clangd-restart-sessions sessions)
    (message "STM32 enabled for %s%s" root
             (if drivers "" " (no ARM compiler found on PATH)"))))

(defun my/stm32-disable ()
  "Disable STM32 support for the current project."
  (interactive)
  (let* ((root (or (my/stm32-active-root default-directory)
                   (user-error "STM32 is disabled in this project")))
         (sessions (my/clangd-project-sessions root)))
    (setq my/stm32-projects (assoc-delete-all root my/stm32-projects))
    (my/clangd-restart-sessions sessions)
    (message "STM32 disabled for %s" root)))

(defun my/stm32-toggle ()
  "Toggle STM32 support for the current project."
  (interactive)
  (if (my/stm32-active-root default-directory)
      (my/stm32-disable)
    (my/stm32-enable)))

(defun my/stm32-build ()
  "Run normal Emacs compilation from the enabled STM32 project root."
  (interactive)
  (let ((default-directory (or (my/stm32-active-root default-directory)
                               (user-error "Enable STM32 in this project first"))))
    (call-interactively #'compile)))

(defun my/stm32-debug ()
  "Connect Dape to an already running GDB server for this STM32 project."
  (interactive)
  (let* ((default-directory (or (my/stm32-active-root default-directory)
                                (user-error "Enable STM32 in this project first")))
         (debugger (or (if my/stm32-debugger
                           (executable-find my/stm32-debugger)
                         (or (executable-find "arm-none-eabi-gdb")
                             (executable-find "gdb-multiarch")))
                       (user-error "Set my/stm32-debugger to a DAP-capable ARM debugger")))
         (elf (expand-file-name (or my/stm32-elf
                                    (read-file-name "Firmware ELF: " nil nil t)))))
    (unless (and (file-regular-p elf) (file-readable-p elf))
      (user-error "Cannot read firmware ELF: %s" elf))
    (unless (and (not (string-empty-p my/stm32-gdb-host))
                 (not (string-match-p "[^[:alnum:].:-]" my/stm32-gdb-host))
                 (integerp my/stm32-gdb-port) (<= 1 my/stm32-gdb-port 65535))
      (user-error "Invalid STM32 GDB server host or port"))
    (unless (eq 0 (call-process debugger nil nil nil "--nx" "--interpreter=dap"))
      (user-error "This GDB lacks DAP support; use DAP-capable GDB or GUD's target remote"))
    (require 'dape)
    (when (bound-and-true-p dape-active-mode) (user-error "Stop the active Dape session first"))
    (let* ((config (copy-tree (cdr (assq 'gdb dape-configs))))
           (host (if (string-match-p ":" my/stm32-gdb-host)
                     (concat "[" my/stm32-gdb-host "]")
                   my/stm32-gdb-host)))
      (unless config (user-error "Dape's GDB configuration is unavailable"))
      (setq config (plist-put config 'ensure #'dape-ensure-command)
            config (plist-put config 'command debugger)
            config (plist-put config 'command-cwd default-directory)
            config (plist-put config :request "attach")
            config (plist-put config :program elf)
            config (plist-put config :target (format "%s:%d" host my/stm32-gdb-port)))
      (dape config))))

(add-hook 'project-find-functions #'my/stm32-find-project t)
(add-hook 'my/clangd-project-argument-functions #'my/stm32-clangd-arguments)
(with-eval-after-load 'my-cmake-debug
  (add-hook 'my/cmake-excluded-project-functions #'my/stm32-active-root))

(provide 'my-stm32)
;;; my-stm32.el ends here
