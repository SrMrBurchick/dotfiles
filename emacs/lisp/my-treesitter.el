;;; my-treesitter.el --- Native Tree-sitter for C/C++, Rust and CMake -*- lexical-binding: t; -*-

;; Emacs 29+ ships `treesit'; this module does not use the older MELPA
;; `tree-sitter' / `tree-sitter-langs' packages.
(require 'treesit)

;; Four independent grammars: C, C++, Rust and CMake.
;; Installed from Emacs with M-x my/treesit-install-grammars.
(dolist (source
         '((c     "https://github.com/tree-sitter/tree-sitter-c")
           (cpp   "https://github.com/tree-sitter/tree-sitter-cpp")
           (rust  "https://github.com/tree-sitter/tree-sitter-rust")
           (cmake "https://github.com/uyha/tree-sitter-cmake")))
  (add-to-list 'treesit-language-source-alist source))

;; Level 4 includes function calls, properties, operators, punctuation etc.
(setq treesit-font-lock-level 4)

;; Retain the 4-column indentation policy from the existing config.
;; Using `k&r' avoids the default GNU 2-column brace-placement style.
;; Tree-sitter indentation is NOT identical to cc-mode's rules.
(setq c-ts-mode-indent-offset 4
      c-ts-mode-indent-style 'k&r
      rust-ts-mode-indent-offset 4
      cmake-ts-mode-indent-offset 4)

(defconst my/treesit-mode-mappings
  '((c-mode     c-ts-mode     c)
    (c++-mode   c++-ts-mode   cpp)
    (rust-mode  rust-ts-mode  rust)
    (cmake-mode cmake-ts-mode cmake))
  "Legacy major mode, native Tree-sitter mode and required grammar.")

(defun my/rust-enable-visuals ()
  "Enable syntax highlighting and line numbers for Rust."
  (font-lock-mode 1)
  (display-line-numbers-mode 1))

(add-hook 'rust-ts-mode-hook #'my/rust-enable-visuals)
(add-hook 'rust-mode-hook #'my/rust-enable-visuals)

(defun my/treesit-enable-available-modes ()
  "Select native modes for installed grammars; retain fallback otherwise."
  (interactive)
  (when (treesit-available-p)
    (dolist (mapping my/treesit-mode-mappings)
      (pcase-let ((`(,legacy ,modern ,language) mapping))
        (if (treesit-language-available-p language)
            (setf (alist-get legacy major-mode-remap-alist) modern)
          ;; Remove only our remap, without changing unrelated custom ones.
          (when (eq (alist-get legacy major-mode-remap-alist) modern)
            (setq major-mode-remap-alist
                  (assq-delete-all legacy major-mode-remap-alist))))))))

(defun my/treesit-install-grammars ()
  "Install missing Tree-sitter grammars; enable remaps for new buffers."
  (interactive)
  (unless (treesit-available-p)
    (user-error "This Emacs executable has no native Tree-sitter support"))
  (dolist (language '(c cpp rust cmake))
    (unless (treesit-language-available-p language)
      (condition-case err
          (progn
            (message "Installing Tree-sitter grammar: %s" language)
            (treesit-install-language-grammar language))
        (error
         (message "Tree-sitter %s: %s"
                  language (error-message-string err))))))
  (my/treesit-enable-available-modes)
  (message "Tree-sitter ready: %s; reopen source buffers (or M-x normal-mode)"
           (mapconcat
            (lambda (language)
              (format "%s=%s" language
                      (if (treesit-language-available-p language) "yes" "no")))
            '(c cpp rust cmake) ", ")))

(my/treesit-enable-available-modes)

(provide 'my-treesitter)
;;; my-treesitter.el ends here
