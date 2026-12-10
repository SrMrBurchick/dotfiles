;;; my-eaf.el --- Optional EAF integration and disabled PDF-tools example. -*- lexical-binding: t; -*-

;; PDF
;; (use-package pdf-tools
;;   :ensure t
;;   :mode ("\\.pdf\\'" . pdf-view-mode)
;;   :config
;;   (pdf-tools-install))

;; EAF: load one framework path, preserve the four existing modules.
(let ((eaf-path (expand-file-name
                  "site-lisp/emacs-application-framework/" user-emacs-directory)))
  (when (file-directory-p eaf-path)
    (add-to-list 'load-path eaf-path)
    (condition-case err
        (progn
          (require 'eaf)
          (require 'eaf-pdf-viewer)
          (require 'eaf-image-viewer)
          (require 'eaf-markdown-previewer)
          (require 'eaf-file-manager))
      (error (display-warning 'my-eaf (error-message-string err))))))

(provide 'my-eaf)
;;; my-eaf.el ends here
