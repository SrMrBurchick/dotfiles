;;; init.el --- Modular Emacs development configuration -*- lexical-binding: t; -*-

;; Ubuntu's Emacs can have native compilation support without a GCC driver.
(unless (executable-find "gcc")
  (setq native-comp-jit-compilation nil
        native-comp-deferred-compilation nil
        native-comp-enable-subr-trampolines nil
        package-native-compile nil))

;; 1. Initialize the package manager first, as in the original init.el.
(require 'package)
(setq package-archives '(("melpa" . "https://melpa.org/packages/")
                         ("gnu" . "https://elpa.gnu.org/packages/")
                         ("nongnu" . "https://elpa.nongnu.org/nongnu/")))
(package-initialize)
(unless package-archive-contents (package-refresh-contents))
(unless (package-installed-p 'use-package) (package-install 'use-package))
(require 'use-package)
(setq use-package-always-ensure t)

;; 2. Load custom modules from ~/.emacs.d/lisp/.
(add-to-list 'load-path (expand-file-name "lisp" user-emacs-directory))

;; 3. Load modules in dependency order.
(require 'my-core)
(require 'my-ui)
(require 'my-theme)
(require 'my-evil)
(require 'my-completion)
(require 'my-debug)
(require 'my-projects)
(require 'my-treemacs)
(require 'my-editing)
(require 'my-treesitter)
(require 'my-lsp)
(require 'my-languages)
(require 'my-windows)
(require 'my-clipboard)
(require 'my-keybindings)
(require 'my-search)
(require 'my-eaf)

;; Platform profiles are opt-in and never restored from history.
(dolist (command '(my/stm32-enable my/stm32-disable my/stm32-toggle
                   my/stm32-build my/stm32-debug))
  (autoload command "my-stm32" nil t))
(dolist (command '(my/unreal-enable my/unreal-disable my/unreal-toggle
                   my/clangd-use-unreal-profile my/clangd-use-default-profile))
  (autoload command "my-unreal" nil t))

;; 4. Keep Customize-generated state out of init.el.
(setq custom-file (expand-file-name "custom.el" user-emacs-directory))
(when (file-readable-p custom-file)
  (load custom-file nil 'nomessage))

(provide 'init)
;;; init.el ends here
