;;; hel-collection-ediff.el --- Hel bindings for Ediff -*- lexical-binding: t -*-
;;; Commentary:
;;
;; All credit goes to the `evil-collection' package.
;;
;;; Code:

(require 'cl-lib)
(require 'hel-collection)
(require 'hel-core)

(declare-function ediff-scroll-horizontally "ediff")
(declare-function ediff-scroll-vertically   "ediff")
(declare-function ediff-jump-to-difference  "ediff")

(defvar ediff-mode-map)
(defvar ediff-3way-comparison-job)
(defvar ediff-number-of-differences)
(defvar ediff-split-window-function)

;;; Config

(defcustom hel-collection-ediff-defaults
  '((ediff-split-window-function . split-window-horizontally)
    (ediff-window-setup-function . ediff-setup-windows-plain))
  "Values hel-collection presets for Ediff's user options.
An alist of (OPTION . VALUE).  The values are applied once, when Ediff
is loaded, and only to the options that still have their standard
value then — an option you have set yourself is never overwritten.
The defaults show the two buffers side by side and keep the control
panel in the same frame, which is what the \"h\" and \"l\" keys expect.

Set this to nil, before Ediff is loaded, to leave Ediff's options alone.
To make Ediff ignore whitespace, as earlier versions of this file did
unconditionally, add (ediff-diff-options . \"-w\") or simply set that
option yourself."
  :type '(alist :key-type (variable :tag "Option")
                :value-type (sexp :tag "Value"))
  :group 'hel-collection)

(defun hel-collection-ediff--apply-defaults ()
  "Apply `hel-collection-ediff-defaults' to the options left untouched."
  (pcase-dolist (`(,option . ,value) hel-collection-ediff-defaults)
    (when (and (boundp option)
               (get option 'standard-value)
               (not (get option 'saved-value))
               (equal (default-value option)
                      (eval (car (get option 'standard-value)) t)))
      (funcall (or (get option 'custom-set) #'set-default) option value))))

(with-eval-after-load 'ediff
  (hel-collection-ediff--apply-defaults))

(hel-set-initial-state 'ediff-mode 'emacs)
(add-hook 'ediff-keymap-setup-hook 'hel-collection-ediff-setup-keys)

;;; Keybindings

;;;###autoload
(defun hel-collection-ediff-setup-keys ()
  "Setup Ediff keys.
Run from `ediff-keymap-setup-hook', with `ediff-mode-map' bound to the
keymap of the session being set up.

The keys go through `hel-collection-key-denylist', and
`hel-collection-setup-hook' is run with the arguments `ediff' and
\(ediff-mode-map).  Unlike for other packages this happens once per
Ediff session rather than once per Emacs session, because Ediff builds
its keymap anew each time."
  (condition-case-unless-debug err
      (progn
        (hel-collection--keymap-set 'ediff-mode-map :state 'emacs
          "d"    'ediff-jump-to-difference
          "H"    'ediff-toggle-hilit
          "j"    'ediff-next-difference
          "k"    'ediff-previous-difference
          "N"    'ediff-previous-difference
          "C-d"  'hel-collection-ediff-scroll-down
          "C-u"  'hel-collection-ediff-scroll-up
          "C-e"  'hel-collection-ediff-scroll-down-1
          "C-y"  'hel-collection-ediff-scroll-up-1
          "g g"  'hel-collection-ediff-first-difference
          "G"    'hel-collection-ediff-last-difference
          "C-z"  'ediff-suspend
          "z l"  'hel-collection-ediff-scroll-right
          "z h"  'hel-collection-ediff-scroll-left
          "u a"  'ediff-restore-diff
          "u b"  'ediff-restore-diff
          "u c"  'ediff-restore-diff)
        (unless (or ediff-3way-comparison-job
                    (eq ediff-split-window-function 'split-window-vertically))
          (hel-collection--keymap-set 'ediff-mode-map :state 'emacs
            "l"  'ediff-copy-A-to-B
            "h"  'ediff-copy-B-to-A))
        (run-hook-with-args 'hel-collection-setup-hook
                            'ediff '(ediff-mode-map)))
    (error (hel-collection--warn 'ediff 'ediff err)))
  (hel-emacs-state))

;;; Help message

;; Idempotent: a second run finds no original key left to replace.
(with-eval-after-load 'ediff
  (let ((messages '(ediff-long-help-message-compare2
                    ediff-long-help-message-compare3
                    ediff-long-help-message-narrow2
                    ediff-long-help-message-word-mode
                    ediff-long-help-message-merge
                    ediff-long-help-message-head
                    ediff-long-help-message-tail))
        (replace '(;;("^" . "  ")
                   ("p,DEL -previous diff " . "  k,N -previous diff ")
                   ("n,SPC -next diff     " . "  j,n -next diff     ")
                   ("    j -jump to diff  " . "    d -jump to diff  ")
                   ("    h -highlighting  " . "    H -highlighting  ")
                   ("  v/V -scroll up/dn  " . "C-u/d -scroll up/dn  ")
                   ("  </> -scroll lt/rt  " . "zh/zl -scroll lt/rt  ")
                   ("  z/q -suspend/quit"   . "C-z/q -suspend/quit"))))
    (dolist (msg messages)
      (cl-loop for (from . to) in replace
               do (setf (symbol-value msg)
                        (replace-regexp-in-string from to (symbol-value msg)))))))

;;; Commands

(defun hel-collection-ediff-scroll-left (&optional arg)
  "Scroll left."
  (interactive "P")
  (let ((last-command-event ?>))
    (ediff-scroll-horizontally arg)))

(defun hel-collection-ediff-scroll-right (&optional arg)
  "Scroll right."
  (interactive "P")
  (let ((last-command-event ?<))
    (ediff-scroll-horizontally arg)))

(defun hel-collection-ediff-scroll-up (&optional arg)
  "Scroll up by half of a page."
  (interactive "P")
  (let ((last-command-event ?V))
    (ediff-scroll-vertically arg)))

(defun hel-collection-ediff-scroll-down (&optional arg)
  "Scroll down by half of a page."
  (interactive "P")
  (let ((last-command-event ?v))
    (ediff-scroll-vertically arg)))

(defun hel-collection-ediff-scroll-down-1 ()
  "Scroll down by a line."
  (interactive)
  (let ((last-command-event ?v))
    (ediff-scroll-vertically 1)))

(defun hel-collection-ediff-scroll-up-1 ()
  "Scroll up by a line."
  (interactive)
  (let ((last-command-event ?V))
    (ediff-scroll-vertically 1)))

(defun hel-collection-ediff-first-difference ()
  "Jump to first difference."
  (interactive)
  (ediff-jump-to-difference 1))

(defun hel-collection-ediff-last-difference ()
  "Jump to last difference."
  (interactive)
  (ediff-jump-to-difference ediff-number-of-differences))

;;; .
(provide 'hel-collection-ediff)
;;; hel-collection-ediff.el ends here
