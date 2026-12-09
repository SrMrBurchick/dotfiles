;;; my-clipboard.el --- Wayland/X11 clipboard integration. -*- lexical-binding: t; -*-

;; Clipboard in GUI Emacs (Wayland/X11), or in terminal Emacs with wl-clipboard.
(defun my/clipboard-text ()
  "Get text from the actual system clipboard."
  (or (and (display-graphic-p)
           (ignore-errors (gui-get-selection 'CLIPBOARD 'STRING)))
      (and (getenv "WAYLAND_DISPLAY") (executable-find "wl-paste")
           (with-temp-buffer
             (when (zerop (call-process "wl-paste" nil t nil "-n"))
               (buffer-string))))
      (and (getenv "DISPLAY") (executable-find "xclip")
           (with-temp-buffer
             (when (zerop (call-process "xclip" nil t nil "-selection" "clipboard" "-o"))
               (buffer-string))))))

(defun my/clipboard-copy (beg end)
  "Copy active selection to the system clipboard using C-c in Visual state."
  (interactive "r")
  (unless (use-region-p)
    (user-error "Select text first (Evil: v or V)"))
  (let ((content (buffer-substring-no-properties beg end)))
    (kill-new content)
    (cond
      ((and (display-graphic-p)
            (ignore-errors (gui-set-selection 'CLIPBOARD content) t)))
      ((and (getenv "WAYLAND_DISPLAY") (executable-find "wl-copy"))
       (call-process-region beg end "wl-copy" nil nil nil))
      ((and (getenv "DISPLAY") (executable-find "xclip"))
       (call-process-region beg end "xclip" nil nil nil "-selection" "clipboard"))
      (t (message "Copied inside Emacs; system clipboard backend is unavailable"))))
  (when (and (fboundp 'evil-visual-state-p) (evil-visual-state-p))
    (evil-exit-visual-state)))

(defun my/clipboard-paste ()
  "Paste system clipboard in Evil Normal, Insert, Visual or Emacs state."
  (interactive)
  (let ((content (my/clipboard-text)))
    (unless (stringp content)
      (user-error "System clipboard unavailable (install wl-clipboard for terminal Wayland)"))
    (when (use-region-p)
      (let ((start (region-beginning))
            (end (region-end)))
        (when (and (fboundp 'evil-visual-state-p) (evil-visual-state-p))
          (evil-exit-visual-state))
        (delete-region start end)
        (goto-char start)))
    (insert content)))

(global-set-key (kbd "C-p") #'my/clipboard-paste)
(with-eval-after-load 'evil
                      (define-key evil-visual-state-map (kbd "C-c") #'my/clipboard-copy)
                      ;; C-v is paste now, so keep Evil visual block reachable via C-c v.
                      (define-key evil-normal-state-map (kbd "C-v") #'evil-visual-block)
                      (dolist (map (list evil-normal-state-map evil-insert-state-map
                                         evil-visual-state-map evil-replace-state-map
                                         evil-emacs-state-map))
                        (define-key map (kbd "C-p") #'my/clipboard-paste)))

(provide 'my-clipboard)
;;; my-clipboard.el ends here
