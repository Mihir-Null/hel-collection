;;; hel-collection-vui.el --- Hel bindings for vui.el -*- lexical-binding: t -*-
;;; Commentary:
;;
;; vui.el (https://github.com/d12frosted/vui.el) renders declarative,
;; component-based user interfaces into buffers in `vui-mode': text with
;; buttons, checkboxes and editable fields.
;;
;; Such a buffer is used like the other special buffers.  It starts in
;; Emacs state, where "j" / "k" move, "TAB" / "S-TAB" (or "C-j" / "C-k")
;; jump between the widgets, "RET" activates the one at point, "g r"
;; refreshes and "q" quits.  "i" switches to Normal state to select and
;; copy text, <escape> switches back.
;;
;; When point enters an editable field Hel switches to Normal state, so
;; the text of the field is edited the Hel way ("i", "a", "c", ...), and
;; back to Emacs state when point leaves it.  "TAB", "S-TAB" and "RET"
;; keep working inside a field.  See `hel-collection-vui-field-state'.
;;
;; hel-collection does not depend on vui: nothing here runs before vui
;; is loaded.
;;
;;; Code:

(require 'hel-collection)

(declare-function widget-field-at "wid-edit")

(defcustom hel-collection-vui-field-state 'normal
  "Hel state to switch to when point enters an editable field of a vui buffer.
vui buffers are in Emacs state.  With `normal' or `insert', Hel switches
to that state when point moves into a field, and back to Emacs state
when it leaves the field.  With nil the state is left alone: in Emacs
state what you type goes straight into the field, as in stock Emacs.

Normal state that you entered yourself with \\`i' outside of a field is
never switched off automatically."
  :type '(choice (const :tag "Normal state" normal)
                 (const :tag "Insert state" insert)
                 (const :tag "Stay in Emacs state" nil))
  :group 'hel-collection)

(defvar-local hel-collection-vui--in-field nil
  "Non-nil while Hel is in a state entered automatically for a field.")

(defun hel-collection-vui--field-h ()
  "Follow point into and out of editable fields with the Hel state.
See `hel-collection-vui-field-state'.  Runs in `post-command-hook'."
  (cond ((widget-field-at (point))
         (when (and hel-collection-vui-field-state
                    (eq hel-state 'emacs))
           (setq hel-collection-vui--in-field t)
           (pcase hel-collection-vui-field-state
             ('insert (hel-insert-state))
             (_ (hel-normal-state)))))
        (hel-collection-vui--in-field
         (setq hel-collection-vui--in-field nil)
         (unless (eq hel-state 'emacs)
           (when (bound-and-true-p hel-multiple-cursors-mode)
             (hel-multiple-cursors-mode -1))
           (hel-emacs-state)))))

(defun hel-collection-vui-setup-h ()
  "Set up the current vui buffer for Hel.  Runs in `vui-mode-hook'."
  (add-hook 'post-command-hook #'hel-collection-vui--field-h nil t))

(hel-collection-setup vui
  (:initial-state 'vui-mode 'emacs)
  (:after-load
    ;; Covers the modes derived from `vui-mode' as well.
    (add-hook 'vui-mode-hook #'hel-collection-vui-setup-h)

    ;; Inside an editable field its own keymap replaces `vui-mode-map',
    ;; so these keys are for the rest of the buffer.  The field keymap
    ;; of vui provides "TAB", "S-TAB" and "RET" itself, in every state.
    (:keymap vui-mode-map
      ;; "g" refreshes upstream; free it as a prefix, as in the other
      ;; special buffers.  "h", "j", "k", "l", "g g", "G" and "i" come from
      ;; Hel's bindings for `special-mode'.
      (:unbind "g")
      (:bind
        "g r"  'vui-refresh
        "C-j"  'vui-forward
        "C-k"  'vui-backward))))

(provide 'hel-collection-vui)
;;; hel-collection-vui.el ends here
