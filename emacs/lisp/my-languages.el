;;; my-languages.el --- Rust/rust-analyzer and CMake language support. -*- lexical-binding: t; -*-

;; Rust: rust-mode/rust-ts-mode + rust-analyzer via lsp-mode.
;; C/C++ stays on Eglot + clangd.
(defun my/rust-refresh-font-lock ()
  "Restart syntax highlighting for Rust buffers."
  (font-lock-mode -1)
  (font-lock-mode 1)
  (font-lock-flush)
  (font-lock-ensure))

(use-package lsp-mode
             :commands (lsp lsp-deferred)
             :custom
             (lsp-rust-server 'rust-analyzer)
             (lsp-completion-provider :capf)
             (lsp-enable-on-type-formatting nil)
             (lsp-inlay-hint-enable t))

(use-package rust-mode
  :ensure t
  :mode ("\\.rs\\'" . rust-mode)
  :hook (rust-mode . my/rust-refresh-font-lock))

;; (add-to-list 'eglot-server-programs
;;              '((rust-ts-mode rust-mode) .
;;                ("rust-analyzer"
;;                 :initializationOptions
;;                 (:check (:command "clippy")))))
;; (add-hook 'rust-mode-hook 'eglot-ensure)

;; (use-package rust-mode
;;              :ensure t
;;              :mode ("\\.rs\\'" . rust-mode)
;;              :hook ((rust-mode . my/rust-refresh-font-lock)
;;                     (rust-ts-mode . my/rust-refresh-font-lock)
;;                     (rust-mode . lsp-deferred)
;;                     (rust-ts-mode . lsp-deferred)))

;; (setq auto-mode-alist
;;       (rassq-delete-all 'rustic-mode auto-mode-alist))
;; (add-to-list 'auto-mode-alist '("\\.rs\\'" . rust-mode))

(defun my/cmake-language-server ()
  "Find the optional CMake language server."
  (or (executable-find "cmake-language-server")
      (let ((path (expand-file-name "~/.local/bin/cmake-language-server")))
        (when (file-executable-p path) path))))

(defun my/cmake-lsp-ensure ()
  "Start lsp-mode in CMake buffers when its server is installed."
  (when (my/cmake-language-server)
    (lsp-deferred)))

(use-package cmake-mode
  :ensure t
  :mode ("CMakeLists\\.txt\\'" "\\.cmake\\'")
  :hook ((cmake-mode . my/cmake-lsp-ensure)
         (cmake-ts-mode . my/cmake-lsp-ensure)))

(use-package cmake-font-lock
  :ensure t
  :after cmake-mode
  :config (cmake-font-lock-activate))
(with-eval-after-load 'lsp-mode
  (when-let* ((server (my/cmake-language-server)))
    (setq lsp-cmake-server-command server))
  (setq lsp-log-io t))

(provide 'my-languages)
;;; my-languages.el ends here
