;;; hel-collection-polymode.el --- Hel integration for polymode -*- lexical-binding: t -*-
;;; Commentary:
;;
;; Polymode shows each chunk of a file (prose, a Python block, ...) in its
;; own indirect buffer with its own major mode, and swaps the buffer in the
;; window when point moves into another chunk.  Hel's state is local to a
;; buffer, so without this file crossing a chunk border in Insert state
;; lands in Normal state.  Polymode ships the same fix for Evil
;; (`polymode-switch-buffer-keep-evil-state-maybe' in polymode-compat.el).
;;
;;; Code:

(require 'hel-collection)

(defvar hel-state)
(defvar polymode-after-switch-buffer-hook)
(declare-function hel-switch-state "hel-core")

(defun hel-collection--polymode-keep-state-h (old-buffer new-buffer)
  "Give NEW-BUFFER the Hel state that OLD-BUFFER had.
Polymode runs this from `polymode-after-switch-buffer-hook'."
  (when (and (buffer-live-p old-buffer)
             (buffer-live-p new-buffer))
    (let ((old-state (buffer-local-value 'hel-state old-buffer)))
      (when (and old-state
                 (not (eq old-state (buffer-local-value 'hel-state new-buffer))))
        (with-current-buffer new-buffer
          (hel-switch-state old-state))))))

(with-eval-after-load 'polymode-core
  (add-hook 'polymode-after-switch-buffer-hook
            #'hel-collection--polymode-keep-state-h))

;;; .
(provide 'hel-collection-polymode)
;;; hel-collection-polymode.el ends here
