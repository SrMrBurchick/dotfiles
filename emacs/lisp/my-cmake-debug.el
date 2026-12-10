;;; my-cmake-debug.el --- Build and debug CMake executables -*- lexical-binding: t; -*-

(require 'cl-lib)
(require 'compile)
(require 'json)
(require 'project)
(require 'savehist)
(require 'subr-x)
(require 'my-projects)

(defvar dape-active-mode)
(defvar dape-configs)

(defgroup my/cmake-debug nil "CMake build and debug settings." :group 'tools)

(defcustom my/cmake-build-directory nil
  "Override the build directory, relative to the source root or absolute."
  :type '(choice (const nil) directory) :group 'my/cmake-debug)

(defcustom my/cmake-debug-configuration "Debug"
  "Preferred debug configuration."
  :type '(choice (const "Debug") (const "RelWithDebInfo")) :group 'my/cmake-debug)

(defcustom my/cmake-run-directory "."
  "Program working directory, relative to the source root or absolute."
  :type 'directory :group 'my/cmake-debug)

(defcustom my/cmake-run-environment nil
  "Environment overrides as an alist of string names and values."
  :type '(alist :key-type string :value-type string) :group 'my/cmake-debug)

(defcustom my/cmake-terminal-command '("kitty")
  "Terminal command and options, followed by the program and arguments.
Set to nil to use Dape output for noninteractive programs."
  :type '(choice (const nil) (repeat string)) :group 'my/cmake-debug)

(defvar my/cmake-debug-projects nil
  "Remembered CMake settings keyed by source root.")
(add-to-list 'savehist-additional-variables 'my/cmake-debug-projects)

(defun my/cmake-setting (root key)
  (plist-get (alist-get root my/cmake-debug-projects nil nil #'equal) key))

(defun my/cmake-save-setting (root key value)
  (setf (alist-get root my/cmake-debug-projects nil nil #'equal)
        (plist-put (alist-get root my/cmake-debug-projects nil nil #'equal) key value)))

(defun my/cmake-cache-value (directory key)
  "Read KEY from DIRECTORY's CMake cache."
  (let ((file (expand-file-name "CMakeCache.txt" directory)))
    (when (file-readable-p file)
      (with-temp-buffer
        (insert-file-contents file)
        (when (re-search-forward (concat "^" (regexp-quote key) ":[^=]+=\\(.*\\)$") nil t)
          (match-string-no-properties 1))))))

(defvar my/cmake-excluded-project-functions nil
  "Functions that return non-nil to skip automatic CMake handling for a root.")

(defun my/cmake-project-root ()
  "Return the primary local CMake source root eligible for this workflow."
  (unless (file-remote-p default-directory)
    (let* ((directory (file-name-as-directory (file-truename default-directory)))
           (dependency-tree
            (locate-dominating-file directory
                                   (lambda (dir)
                                     (equal (file-name-nondirectory
                                             (directory-file-name dir)) "_deps"))))
           ;; FetchContent Git repositories inside build trees belong to
           ;; the source tree named by the outer CMake cache.
           (build (locate-dominating-file
                   (if dependency-tree (file-name-parent-directory dependency-tree) directory)
                   "CMakeCache.txt"))
           (owner (and build (my/cmake-cache-value build "CMAKE_HOME_DIRECTORY")))
           (directory (if dependency-tree (file-name-parent-directory dependency-tree) directory))
           (repository (locate-dominating-file directory ".git"))
           root)
      (while directory
        (when (file-readable-p (expand-file-name "CMakeLists.txt" directory))
          (setq root directory))
        (setq directory (unless (equal directory repository) (file-name-parent-directory directory))))
      (when (and owner (file-readable-p (expand-file-name "CMakeLists.txt" owner)))
        (setq root (file-name-as-directory (file-truename owner))))
      (when (and root
                 (not (run-hook-with-args-until-success
                       'my/cmake-excluded-project-functions root)))
        root))))

(defun my/cmake-preset (&optional select)
  "Get the saved configure preset, prompting if needed or if SELECT is set."
  (let* ((root default-directory)
         (project-find-functions (list (lambda (_) (cons 'transient root))))
         (presets (cmake-integration-get-configure-presets))
         (saved (unless select (my/cmake-setting root :preset)))
         (name (or saved
                   (and (or presets select)
                        (completing-read "Configure preset: "
                                         (cons "[isolated build]"
                                               (mapcar (lambda (p) (alist-get 'name p)) presets))
                                         nil t))))
         (preset (seq-find (lambda (p) (equal name (alist-get 'name p))) presets)))
    (when (and (stringp name) (not (equal name "[isolated build]")) (null preset))
      (user-error "Saved configure preset is unavailable; select another"))
    (my/cmake-save-setting root :preset (or (alist-get 'name preset) 'isolated))
    preset))

(defun my/cmake-select-preset ()
  "Select a configure preset or an isolated debug build."
  (interactive)
  (unless (require 'cmake-integration nil t)
    (user-error "Install cmake-integration with M-x my/cmake-install-integration"))
  (let ((default-directory (or (my/cmake-project-root) (user-error "No local CMake project"))))
    (my/cmake-preset t)))

(defun my/cmake-debug-config (build)
  "Return the preferred available debug configuration in BUILD."
  (let ((configs (or (my/cmake-cache-value build "CMAKE_CONFIGURATION_TYPES")
                     (my/cmake-cache-value build "CMAKE_BUILD_TYPE"))))
    (seq-find (lambda (name) (member name (split-string (or configs "") ";" t)))
              (list my/cmake-debug-configuration "Debug" "RelWithDebInfo"))))

(defun my/cmake-build-tree (root)
  "Return (BUILD PRESET) for ROOT, preferring existing compatible caches."
  (let* ((override (or my/cmake-build-directory (and (boundp 'cmake-integration-build-dir)
                                                      (local-variable-p 'cmake-integration-build-dir)
                                                      cmake-integration-build-dir)))
         (saved (my/cmake-setting root :preset))
         (existing
          (unless (or override saved)
            (seq-filter
             (lambda (dir)
               (let ((owner (and (file-directory-p dir)
                                 (my/cmake-cache-value dir "CMAKE_HOME_DIRECTORY"))))
                 (and owner (file-equal-p owner root) (my/cmake-debug-config dir))))
             (cons root (append (directory-files root t "^[^.]")
                                (file-expand-wildcards (expand-file-name "out/build/*" root))))))))
    (cond
     (override (list (expand-file-name override root)))
     (existing
      (let ((build (or (car (member (my/cmake-setting root :build) existing))
                       (if (cdr existing)
                           (completing-read "CMake build directory: " existing nil t)
                         (car existing)))))
        (my/cmake-save-setting root :build build)
        (list build)))
     (t
      (let* ((default-directory root)
             (project-find-functions (list (lambda (_) (cons 'transient root))))
             (preset (my/cmake-preset))
             (binary (and preset (cmake-integration--get-binaryDir-with-replacements preset))))
        (when (and preset (or (null binary) (string-match-p "[$]" binary)))
          (user-error "Unresolved preset binaryDir; set my/cmake-build-directory"))
        (list (expand-file-name (or binary "build-emacs-debug") root) preset))))))

(defun my/cmake-codemodel (build)
  "Return the current File API codemodel filename for BUILD."
  (let* ((reply (expand-file-name ".cmake/api/v1/reply" build))
         (index (and (file-directory-p reply)
                     (car (last (directory-files reply t "^index-.*\\.json$"))))))
    (when-let* ((index)
                (object (seq-find (lambda (item) (equal (alist-get 'kind item) "codemodel"))
                                  (alist-get 'objects (json-read-file index)))))
      (expand-file-name (alist-get 'jsonFile object) reply))))

(defun my/cmake-executables (root build config)
  "Return the executable targets in BUILD for CONFIG and source ROOT."
  (let* ((file (my/cmake-codemodel build))
         (model (and file (json-read-file file)))
         (configuration (seq-find (lambda (item) (equal (alist-get 'name item) config))
                                  (alist-get 'configurations model))))
    (unless (and configuration (file-equal-p root (alist-get 'source (alist-get 'paths model))))
      (user-error "No CMake codemodel for %s in %s" config build))
    (cl-loop for ref across (cmake-integration--get-targets-from-configuration configuration)
             for target = (json-read-file (expand-file-name (alist-get 'jsonFile ref)
                                                            (file-name-directory file)))
             for directory = (expand-file-name (alist-get 'source (alist-get 'paths target)) root)
             when (and (equal (alist-get 'type target) "EXECUTABLE")
                       (not (seq-empty-p (alist-get 'artifacts target)))
                       (or (file-equal-p directory root) (file-in-directory-p directory root))
                       (not (file-in-directory-p directory (expand-file-name "_deps" build))))
             collect (cons (alist-get 'name target) target))))

(defun my/cmake-compilation (root arguments success)
  "Run CMake with ARGUMENTS in ROOT. Call SUCCESS only on exit zero."
  (let* ((default-directory root)
         (name (format "*CMake %s*" (abbreviate-file-name (directory-file-name root))))
         (compilation-buffer-name-function (lambda (_) name)))
    (when (process-live-p (get-buffer-process name))
      (user-error "A CMake operation is already running for %s" root))
    (with-current-buffer
        (compilation-start (mapconcat #'shell-quote-argument (cons "cmake" arguments) " "))
      (letrec ((finish (lambda (_buffer status)
                         (remove-hook 'compilation-finish-functions finish t)
                         (when (equal status "finished\n")
                           (condition-case err (funcall success)
                             (error (message "CMake: %s" (error-message-string err))))))))
        (add-hook 'compilation-finish-functions finish nil t)))))

(defun my/cmake-build-preset (root preset config)
  "Select a build preset for configure PRESET and CONFIG, if available."
  (when preset
    (let* ((default-directory root)
           (project-find-functions (list (lambda (_) (cons 'transient root))))
           (key (cons (alist-get 'name preset) config))
           (saved (my/cmake-setting root :build-presets))
           (matches (seq-filter
                     (lambda (item)
                       (let ((configuration (alist-get 'configuration item)))
                         (or (null configuration) (equal configuration config))))
                     (cmake-integration-get-build-presets preset)))
           (names (mapcar (lambda (item) (alist-get 'name item)) matches))
           (name (or (car (member (alist-get key saved nil nil #'equal) names))
                     (if (cdr names)
                         (completing-read "CMake build preset: " names nil t)
                       (car names)))))
      (when name
        (setf (alist-get key saved nil nil #'equal) name)
        (my/cmake-save-setting root :build-presets saved))
      name)))

(defun my/cmake-target-operation (root build preset config source action launch)
  "Choose a target, then build it and invoke LAUNCH when requested."
  (let* ((targets (my/cmake-executables root build config))
         (saved (my/cmake-setting root :target))
         (suggested
          (and source
               (seq-find (lambda (entry)
                           (seq-some (lambda (item)
                                       (file-equal-p source (expand-file-name (alist-get 'path item) root)))
                                     (alist-get 'sources (cdr entry))))
                         targets)))
         (target (cond ((null targets) (user-error "No executable targets in %s" root))
                       ((null (cdr targets)) (caar targets))
                       ((and (not (eq action 'select)) (assoc saved targets)) saved)
                       (t (completing-read "CMake executable target: " targets nil t nil nil
                                           (or (car suggested) (caar targets)))))))
    (my/cmake-save-setting root :target target)
    (unless (eq action 'select)
      (let ((build-preset (my/cmake-build-preset root preset config)))
        (my/cmake-compilation
         root (append (if build-preset (list "--build" "--preset" build-preset)
                        (list "--build" build))
                      (list "--config" config "--target" target))
         (lambda ()
           (when launch
             (let* ((data (cdr (assoc target (my/cmake-executables root build config))))
                    (artifact (alist-get 'path (seq-first (alist-get 'artifacts data))))
                    (program (and artifact (expand-file-name artifact build))))
               (unless (and program (file-regular-p program) (file-executable-p program))
                 (user-error "No executable artifact for %s" target))
               (funcall launch program)))))))))

(defun my/cmake-operation (action &optional root)
  "Run a CMake ACTION for ROOT, defaulting to the current project."
  (unless (require 'cmake-integration nil t)
    (user-error "Install cmake-integration with M-x my/cmake-install-integration"))
  (let* ((root (or root (my/cmake-project-root) (user-error "No local CMake project")))
         (tree (my/cmake-build-tree root))
         (build (car tree))
         (preset (cadr tree))
         (owner (my/cmake-cache-value build "CMAKE_HOME_DIRECTORY"))
         (preferred my/cmake-debug-configuration)
         (config (my/cmake-debug-config build))
         (source buffer-file-name)
         (cwd my/cmake-run-directory)
         (environment my/cmake-run-environment)
         (terminal my/cmake-terminal-command)
         (launch (and (memq action '(debug run))
                      (lambda (program)
                        (let ((my/cmake-run-directory cwd)
                              (my/cmake-run-environment environment)
                              (my/cmake-terminal-command terminal))
                          (my/cmake-launch root program action)))))
         (prepare (lambda ()
                    (let* ((my/cmake-debug-configuration preferred)
                           (configuration (or (my/cmake-debug-config build)
                                              (user-error "Build has neither Debug nor RelWithDebInfo"))))
                      (unless (eq action 'configure)
                        (my/cmake-target-operation root build preset configuration source action launch))))))
    (unless (executable-find "cmake") (user-error "CMake was not found"))
    (when (and owner (not (file-equal-p owner root)))
      (user-error "CMake cache in %s belongs to %s" build owner))
    (when (and owner (not config))
      (user-error "%s has neither Debug nor RelWithDebInfo; choose another build tree" build))
    (unless (eq action 'select)
      (save-some-buffers nil (lambda () (and buffer-file-name
                                            (file-in-directory-p buffer-file-name root)))))
    (if (and config (my/cmake-codemodel build) (not (eq action 'configure)))
        (funcall prepare)
      (when (and (file-exists-p (expand-file-name "CMakeCache.txt" build))
                 (not (yes-or-no-p (format "Regenerate existing CMake build in %s? " build))))
        (user-error "Existing CMake cache left as-is"))
      (let ((query (expand-file-name ".cmake/api/v1/query/codemodel-v2" build)))
        (make-directory (file-name-directory query) t)
        (make-empty-file query t))
      (my/cmake-compilation
       root (append (list "-S" root "-B" build)
                    (cond (preset (list "--preset" (alist-get 'name preset)))
                          ((not owner) (list (concat "-DCMAKE_BUILD_TYPE=" preferred)))))
       prepare))))

(defun my/cmake-select-debug-target ()
  "Select and remember an executable target."
  (interactive)
  (my/cmake-operation 'select))

(defun my/cmake-set-program-arguments ()
  "Set this project's program arguments, with shell quoting."
  (interactive)
  (let ((root (or (my/cmake-project-root) (user-error "No local CMake project"))))
    (my/cmake-save-setting root :arguments
                           (read-string "Program arguments: " (my/cmake-setting root :arguments)))))

(defun my/cmake-configure ()
  "Configure the chosen CMake build tree."
  (interactive)
  (my/cmake-operation 'configure))

(defun my/cmake-build ()
  "Build the selected executable."
  (interactive)
  (my/cmake-operation 'build))

(defun my/cmake-run ()
  "Build and run the selected executable in a terminal."
  (interactive)
  (my/cmake-operation 'run))

(defvar my/cmake-debug-terminal nil "Process owning the GDB inferior terminal.")

(defun my/cmake-close-debug-terminal ()
  "Close the terminal owned by the CMake debug session."
  (when (process-live-p my/cmake-debug-terminal)
    (delete-process my/cmake-debug-terminal))
  (setq my/cmake-debug-terminal nil))

(defun my/cmake-open-debug-terminal ()
  "Start the real terminal and return its (TTY TERM)."
  (my/cmake-close-debug-terminal)
  (let ((handshake (make-temp-file "dape-tty-"))
        (deadline (+ (float-time) 4)))
    (unwind-protect
        (progn
          (setq my/cmake-debug-terminal
                (make-process
                 :name "dape-terminal" :noquery t :connection-type 'pipe
                 :buffer (get-buffer-create "*Dape Terminal Log*")
                 :command (append my/cmake-terminal-command
                                  (list "sh" "-c"
                                        "printf '%s\\n%s\\n' \"$(tty)\" \"$TERM\" > \"$1\"; exec sleep infinity"
                                        "dape-terminal" handshake))))
          (while (and (process-live-p my/cmake-debug-terminal) (< (float-time) deadline)
                      (zerop (file-attribute-size (file-attributes handshake))))
            (accept-process-output my/cmake-debug-terminal 0.05))
          (let ((response (with-temp-buffer
                            (insert-file-contents handshake)
                            (split-string (buffer-string) "\n" t))))
            (unless (and (process-live-p my/cmake-debug-terminal)
                         (string-match-p "^/dev/pts/[0-9]+$" (or (car response) ""))
                         (file-exists-p (car response)))
              (user-error "Could not open a debug PTY; see *Dape Terminal Log*"))
            response))
      (delete-file handshake))))

(defun my/cmake-launch (root program action)
  "Launch PROGRAM from ROOT in a terminal or through Dape."
  (let* ((default-directory (file-name-as-directory (expand-file-name my/cmake-run-directory root)))
         (args (split-string-shell-command (or (my/cmake-setting root :arguments) "")))
         (process-environment (copy-sequence process-environment)))
    (unless (file-directory-p default-directory)
      (user-error "Program working directory does not exist: %s" default-directory))
    (dolist (entry my/cmake-run-environment)
      (setenv (car entry) (cdr entry)))
    (if (eq action 'run)
        (if my/cmake-terminal-command
            (make-process :name "cmake-run" :noquery t
                          :command (append my/cmake-terminal-command (list program) args))
          (user-error "Set my/cmake-terminal-command to run an executable"))
      (require 'dape)
      (when dape-active-mode (user-error "A Dape session is already active"))
      (let ((config (copy-tree (cdr (assq 'gdb dape-configs))))
            (environment (copy-tree my/cmake-run-environment)))
        (unless config (user-error "Dape's GDB configuration is unavailable"))
        (condition-case err
            (progn
              (setq config (plist-put config 'command-cwd default-directory))
              (when my/cmake-terminal-command
                (pcase-let ((`(,tty ,term) (my/cmake-open-debug-terminal)))
                  (setq config (plist-put config 'command-args
                                          (append (plist-get config 'command-args)
                                                  (list "-iex" (concat "set inferior-tty " tty)))))
                  (when term (setf (alist-get "TERM" environment nil nil #'equal) term))))
              (setq config (plist-put config :program program)
                    config (plist-put config :args (vconcat args))
                    config (plist-put config 'command-env
                                      (cl-loop for (name . value) in environment
                                               append (list name value)))
                    config (plist-put config :cwd default-directory))
              (dape config))
          ((error quit) (my/cmake-close-debug-terminal)
           (signal (car err) (cdr err))))))))

(provide 'my-cmake-debug)
;;; my-cmake-debug.el ends here
