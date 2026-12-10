;;; my-lsp.el --- LSP, Eglot, clangd profiles and xref. -*- lexical-binding: t; -*-

(require 'project)
(require 'savehist)
(require 'treesit)

;; ============================================================
;; LSP state
;; ============================================================

(defun my/eglot-active-p ()
  "Return non-nil if the current buffer is managed by Eglot."
  (and (fboundp 'eglot-managed-p)
       (eglot-managed-p)))

(defun my/lsp-active-p ()
  "Return non-nil if lsp-mode is active in the current buffer."
  (bound-and-true-p lsp-mode))

;; ============================================================
;; Clangd profiles
;; ============================================================

(savehist-mode 1)

(defvar my/clangd-default-args
  '("--background-index"
    "--completion-style=detailed"
    "--header-insertion=never"
    "--log=error")
  "Default clangd arguments.")

(defvar my/clangd-project-argument-functions nil
  "Functions returning additional clangd arguments for a project root.")

(defun my/clangd-command (_interactive &optional project)
  "Return the clangd command for PROJECT."
  (let* ((project (or project (project-current nil)))
         (root (and project (file-name-as-directory (project-root project)))))
    (append '("clangd") my/clangd-default-args
            (when root
              (apply #'append
                     (mapcar (lambda (fn) (funcall fn root))
                             my/clangd-project-argument-functions))))))

(defun my/clangd-project-sessions (root)
  "Capture C-family Eglot sessions affected by a profile change at ROOT."
  (let (sessions affected)
    (dolist (buffer (buffer-list))
      (with-current-buffer buffer
        (when (and (derived-mode-p 'c-mode 'c++-mode 'c-ts-mode 'c++-ts-mode)
                   (my/eglot-active-p))
          (let ((server (eglot-current-server)))
            (when server
              (push buffer (alist-get server sessions))
              (when (and (file-in-directory-p default-directory root)
                         (let ((project (project-current nil)))
                           (or (null project) (file-equal-p (project-root project) root))))
                (push server affected)))))))
    (seq-filter (lambda (session) (memq (car session) affected)) sessions)))

(defun my/clangd-restart-sessions (sessions)
  "Stop SESSIONS and queue fresh Eglot connections in their buffers."
  (dolist (session sessions)
    (eglot-shutdown (car session))
    ;; eglot-reconnect reuses the old command, including its arguments.
    (dolist (buffer (cdr session))
      (when (buffer-live-p buffer)
        (with-current-buffer buffer (eglot-ensure))))))

(defun my/clangd-ensure ()
  "Start Eglot for C/C++ when clangd is available."
  (when (executable-find "clangd" (file-remote-p default-directory))
    (eglot-ensure)))

;; ============================================================
;; Syntax highlighting
;; ============================================================

(defun my/refresh-syntax-highlighting ()
  "Force refresh syntax highlighting in the current buffer."
  (interactive)
  (font-lock-mode 1)
  (font-lock-flush)
  (font-lock-ensure))

(add-hook 'c++-mode-hook
          #'my/refresh-syntax-highlighting)

(add-hook 'c++-ts-mode-hook
          #'my/refresh-syntax-highlighting)

;; Treat .inl files as C++.
(add-to-list 'auto-mode-alist
             '("\\.inl\\'" . c++-mode))

;; ============================================================
;; Eglot
;; ============================================================

(use-package eglot
  :ensure nil
  :demand t

  :hook ((c-mode       . my/clangd-ensure)
         (c++-mode     . my/clangd-ensure)
         (c-ts-mode    . my/clangd-ensure)
         (c++-ts-mode  . my/clangd-ensure)
         (rust-mode    . eglot-ensure)
         (rust-ts-mode . eglot-ensure))

  :config

  ;; Emacs handles indentation and formatting.
  (setq eglot-ignored-server-capabilities
        '(:documentOnTypeFormattingProvider
          :documentFormattingProvider
          :documentRangeFormattingProvider))

  ;; Custom clangd command with per-project profiles.
  (add-to-list 'eglot-server-programs
               '((c-mode
                  c++-mode
                  c-ts-mode
                  c++-ts-mode)
                 . my/clangd-command))

  (setq eglot-autoshutdown t
        eglot-events-buffer-size 0))

;; ============================================================
;; Eglot inlay hints
;; ============================================================

(defun my/eglot-configure-buffer ()
  "Configure inlay hints in Eglot-managed buffers."
  (when (and (my/eglot-active-p)
             (derived-mode-p 'c-mode
                             'c++-mode
                             'c-ts-mode
                             'c++-ts-mode)
             (fboundp 'eglot-inlay-hints-mode))
    (eglot-inlay-hints-mode 1)))

(add-hook 'eglot-managed-mode-hook
          #'my/eglot-configure-buffer)

;; ============================================================
;; C++ scope breadcrumbs
;; ============================================================

(use-package breadcrumb
  :pin gnu
  :commands breadcrumb-imenu-crumbs
  :custom
  (breadcrumb-imenu-max-length 1.0)
  (breadcrumb-imenu-crumb-separator " › "))

(defcustom my/c++-scope-breadcrumbs t
  "Show Imenu scope breadcrumbs in Eglot-managed C++ files.
Changes take effect the next time Eglot starts managing a buffer."
  :type 'boolean
  :group 'eglot)

(defun my/c++-member-access ()
  "Return the access of the enclosing member declared inside a C++ type."
  (when (and (treesit-available-p) (treesit-language-available-p 'cpp))
    (let* ((parser (or (car (treesit-parser-list nil 'cpp))
                       (treesit-parser-create 'cpp)))
           (node (treesit-node-at (point) parser))
           (parent (treesit-node-parent node)))
      (while (and parent
                  (not (equal (treesit-node-type parent) "field_declaration_list")))
        (setq node parent
              parent (treesit-node-parent node)))
      (when parent
        (let ((type (treesit-node-type (treesit-node-parent parent))))
          (when (member type '("class_specifier" "struct_specifier" "union_specifier"))
            (unless (equal (treesit-node-type node) "access_specifier")
              (setq node (treesit-node-prev-sibling node t)))
            (while (and node (not (equal (treesit-node-type node) "access_specifier")))
              (setq node (treesit-node-prev-sibling node t)))
            (if node
                (treesit-node-text node t)
              (if (equal type "class_specifier") "private" "public"))))))))

(defun my/c++-scope-crumbs ()
  "Style qualified clangd names in the breadcrumb header."
  (unless (my/lsp-active-p)
    (when-let* ((crumbs (breadcrumb-imenu-crumbs))
                ((not (string-empty-p crumbs))))
      (let (leaf)
        (setq crumbs (copy-sequence crumbs))
        (save-match-data
          (let ((start 0))
            (while (< start (length crumbs))
              (let ((end (next-single-property-change start 'face crumbs (length crumbs)))
                    (face (get-text-property start 'face crumbs)))
		(when (eq face 'breadcrumb-imenu-leaf-face)
                  (setq leaf start))
		(when (memq face
                            '(breadcrumb-imenu-crumbs-face breadcrumb-imenu-leaf-face))
                  ;; Only style leading qualifiers. Leave operator names and
                  ;; template spellings intact.
                  (while (and (string-match "[[:alpha:]_][[:alnum:]_]*::" crumbs start)
                              (= (match-beginning 0) start)
                              (< (match-end 0) end))
                    (let ((separator (- (match-end 0) 2)))
                      (put-text-property start separator 'face
					 'breadcrumb-imenu-crumbs-face crumbs)
                      (put-text-property separator (match-end 0) 'display
					 (propertize breadcrumb-imenu-crumb-separator
                                                     'face 'breadcrumb-face)
					 crumbs))
                    (setq start (match-end 0))))
		(setq start end)))))
        (when-let* ((leaf) (access (my/c++-member-access)))
          (setq crumbs (concat (substring crumbs 0 leaf)
                               (propertize (format "[%s]" access) 'face
                                           (pcase access
                                             ("public" 'success)
                                             ("protected" 'warning)
                                             (_ 'font-lock-keyword-face)))
                               " " (substring crumbs leaf))))
        (concat "  " crumbs "  ")))))

(defconst my/c++-scope-header
  '(:eval (my/c++-scope-crumbs))
  "Header line element for C++ scope breadcrumbs.")

(defvar breadcrumb--last-update-tick)

(defun my/c++-retry-interrupted-imenu (index-function)
  "Let Breadcrumb retry when input interrupts INDEX-FUNCTION."
  (let ((index (funcall index-function)))
    (when (and non-essential (null index) (input-pending-p))
      ;; Breadcrumb records the buffer tick before its idle Imenu request.
      ;; Reconsider that tick at the next redisplay after input is handled.
      (setq-local breadcrumb--last-update-tick 0))
    index))

(defun my/c++-update-scope-header ()
  "Set up or remove the C++ scope header as Eglot attaches or detaches."
  (when (derived-mode-p 'c++-mode 'c++-ts-mode)
    (if (and my/c++-scope-breadcrumbs
             buffer-file-name
             (not (minibufferp))
             (my/eglot-active-p)
             (not (my/lsp-active-p)))
        ;; Eglot's Imenu supplies symbol ranges and clangd's qualified names.
        (unless header-line-format
          (setq-local header-line-format (list my/c++-scope-header))
          (add-function :around (local 'imenu-create-index-function)
                        #'my/c++-retry-interrupted-imenu))
      (when (and (consp header-line-format)
                 (memq my/c++-scope-header header-line-format))
        (setq-local header-line-format
                    (remq my/c++-scope-header header-line-format)))
      (remove-function (local 'imenu-create-index-function)
                       #'my/c++-retry-interrupted-imenu))))

(add-hook 'eglot-managed-mode-hook #'my/c++-update-scope-header)

;; ============================================================
;; lsp-mode compatibility
;; ============================================================

;; Use Corfu instead of Company.
;; Disable snippets because Yasnippet is not installed.
(with-eval-after-load 'lsp-mode
  (setq lsp-enable-snippet nil
        lsp-completion-provider :none))

;; ============================================================
;; Code actions
;; ============================================================

(defun my/code-actions ()
  "Show available LSP code actions."
  (interactive)
  (cond
   ((my/eglot-active-p)
    (call-interactively #'eglot-code-actions))

   ((my/lsp-active-p)
    (call-interactively #'lsp-execute-code-action))

   (t
    (user-error "No active LSP server in this buffer"))))

;; ============================================================
;; Navigation and refactoring
;; ============================================================

(defun my/find-references ()
  "Find references to the symbol at point."
  (interactive)
  (call-interactively #'xref-find-references))

(defun my/find-definition ()
  "Find the definition of the symbol at point."
  (interactive)
  (call-interactively #'xref-find-definitions))

(defun my/rename-symbol ()
  "Rename the symbol at point using the active LSP client."
  (interactive)
  (cond
   ((my/eglot-active-p)
    (call-interactively #'eglot-rename))

   ((my/lsp-active-p)
    (call-interactively #'lsp-rename))

   (t
    (user-error "No active LSP server in this buffer"))))

;; ============================================================
;; Keybindings
;; ============================================================

(global-set-key (kbd "C-c a") #'my/code-actions)
(global-set-key (kbd "C-c h") #'my/refresh-syntax-highlighting)

(with-eval-after-load 'evil
  (define-key evil-normal-state-map
              (kbd "g a")
              #'my/code-actions))

(provide 'my-lsp)
;;; my-lsp.el ends here
