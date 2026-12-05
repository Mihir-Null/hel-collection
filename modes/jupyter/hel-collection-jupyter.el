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

(hel-collection-setup jupyter-repl
  (:after-load
    (:keymap jupyter-repl-mode-map
      (:bind :state normal
        ;; Cells of the REPL: an input and its output.
        "C-j"  'jupyter-repl-forward-cell
        "C-k"  'jupyter-repl-backward-cell
        "] c"  'jupyter-repl-forward-cell
        "[ c"  'jupyter-repl-backward-cell
        "g r"  'hel-collection-jupyter-repl-restart-kernel
        "Z Q"  'jupyter-repl-shutdown-kernel))))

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

;;; .
(provide 'hel-collection-jupyter)
;;; hel-collection-jupyter.el ends here
