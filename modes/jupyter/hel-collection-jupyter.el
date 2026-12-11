;;; hel-collection-jupyter.el --- Hel bindings for emacs-jupyter -*- lexical-binding: t -*-
;;; Commentary:
;;
;; The REPL buffer and the kernel list of a Jupyter server.  Evaluation keys
;; in source buffers belong to the user configuration (see Helheim's
;; `helheim-jupyter' module), since they live in a minor mode.
;;
;;; Code:

(require 'hel-collection)

(declare-function jupyter-repl-restart-kernel "jupyter-repl")
(declare-function jupyter-repl-shutdown-kernel "jupyter-repl")
(declare-function jupyter-repl-cell-code-beginning-position "jupyter-repl")

(hel-collection-setup jupyter-repl
  (:after-load
    (:keymap jupyter-repl-mode-map
      ;; Not a comint buffer, so Hel's comint remaps do not apply: insert
      ;; keys on an old cell jump to the input cell first.
      (:bind
        "<remap> <hel-insert>"      'hel-collection-jupyter-repl-insert      ; i
        "<remap> <hel-append>"      'hel-collection-jupyter-repl-append      ; a
        "<remap> <hel-insert-line>" 'hel-collection-jupyter-repl-insert-line ; I
        "<remap> <hel-append-line>" 'hel-collection-jupyter-repl-append-line ; A
        "<remap> <hel-change>"      'hel-collection-jupyter-repl-change)     ; c
      (:bind :state normal
        ;; Cells of the REPL: an input and its output.
        "C-j"  'jupyter-repl-forward-cell
        "C-k"  'jupyter-repl-backward-cell
        "] c"  'jupyter-repl-forward-cell
        "[ c"  'jupyter-repl-backward-cell
        "g r"  'hel-collection-jupyter-repl-restart-kernel
        "Z Q"  'hel-collection-jupyter-repl-shutdown-kernel))))

(hel-collection-setup jupyter-server
  (:after-load
    (:keymap jupyter-server-kernel-list-mode-map
      ;; "g" and "r" both revert upstream; free "g" as a prefix, as in
      ;; the other list modes.
      (:unbind "g")
      (:bind
        "g r"  'revert-buffer
        "g o"  'jupyter-server-kernel-list-new-repl
        "C-j"  'next-line
        "C-k"  'previous-line))))

;;; Commands

;; g r
(defun hel-collection-jupyter-repl-restart-kernel ()
  "Restart the REPL's kernel after confirmation.
Restarting loses every variable and import of the session, and \"g r\"
is easy to press out of habit: it refreshes or finds references elsewhere."
  (interactive)
  (when (y-or-n-p "Restart the kernel, losing its state? ")
    (call-interactively #'jupyter-repl-restart-kernel)))

;; Z Q
(defun hel-collection-jupyter-repl-shutdown-kernel ()
  "Shut down the REPL's kernel after confirmation.
\"Z Q\" aborts an edit in other modes and is easy to press out of habit."
  (interactive)
  (when (y-or-n-p "Shut down the kernel, losing its state? ")
    (call-interactively #'jupyter-repl-shutdown-kernel)))

;;;; Insert keys

(defun hel-collection--jupyter-repl-input-p ()
  "Return non-nil if point is in the REPL's input cell."
  (>= (point) (or (ignore-errors
                    (save-excursion
                      (goto-char (point-max))
                      (jupyter-repl-cell-code-beginning-position)))
                  (point-max))))

(defun hel-collection--jupyter-repl-goto-input ()
  "Move point to the start of the input cell, out of the old cells."
  (hel-disable-multiple-cursors-mode)
  (deactivate-mark)
  (goto-char (point-max))
  (goto-char (jupyter-repl-cell-code-beginning-position)))

;; i
(hel-define-command hel-collection-jupyter-repl-insert ()
  "Switch to Insert state, jumping to the input cell if point is not in it."
  :multiple-cursors nil
  (interactive)
  (unless (hel-collection--jupyter-repl-input-p)
    (hel-collection--jupyter-repl-goto-input))
  (hel-insert))

;; a
(hel-define-command hel-collection-jupyter-repl-append ()
  "Switch to Insert state after selection, or in the input cell."
  :multiple-cursors nil
  (interactive)
  (unless (hel-collection--jupyter-repl-input-p)
    (hel-collection--jupyter-repl-goto-input))
  (hel-append))

;; I
(hel-define-command hel-collection-jupyter-repl-insert-line ()
  "Go to the beginning of the line, in the input cell, and switch to Insert state."
  :multiple-cursors nil
  (interactive)
  (unless (hel-collection--jupyter-repl-input-p)
    (hel-collection--jupyter-repl-goto-input))
  (hel-insert-line))

;; A
(hel-define-command hel-collection-jupyter-repl-append-line ()
  "Go to the end of the line, in the input cell, and switch to Insert state."
  :multiple-cursors nil
  (interactive)
  (unless (hel-collection--jupyter-repl-input-p)
    (hel-collection--jupyter-repl-goto-input))
  (hel-append-line))

;; c
(hel-define-command hel-collection-jupyter-repl-change ()
  "Delete selection and switch to Insert state.
Outside the input cell, jump to it instead of deleting."
  :multiple-cursors nil
  (interactive)
  (if (hel-collection--jupyter-repl-input-p)
      (hel-change)
    (hel-collection--jupyter-repl-goto-input)
    (hel-insert-state 1)))

;;; .
(provide 'hel-collection-jupyter)
;;; hel-collection-jupyter.el ends here
