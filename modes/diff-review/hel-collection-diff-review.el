;;; hel-collection-diff-review.el --- Hel bindings for diff-review -*- lexical-binding: t -*-
;;
;; This file is not part of GNU Emacs.
;;
;;; Commentary:
;;
;; Hel keybindings that integrate it with diff-review.
;; https://github.com/xiaoxinghu/diff-review
;;
;; The overview and the sidebar are Magit sections, so they work the way
;; Magit's buffers do here: Emacs state, the package's own letter keys,
;; plus Hel's line motions.  `g' becomes a prefix as in Magit, so the
;; rescan moves to `g r'.  The `z' fold keys come from the magit-section
;; mode file.
;;
;; A file under review is a real file in Normal state.  Its commands stay
;; under `diff-review-command-prefix' (C-c _); Normal state adds the
;; bracket motions for hunks and comment threads.  `] e' and `[ e' walk
;; the hunks too, since a review sets `next-error-function'.
;;
;;; Code:

(require 'hel)
(require 'hel-collection)

;;; Overview and sidebar

(hel-collection-setup diff-review
  (:initial-state diff-review-mode emacs)
  (:initial-state diff-review-sidebar-mode emacs)
  (:after-load
    ;; The sidebar's map has this one as its parent.
    (:keymap diff-review-mode-map
      (:unbind "g")
      (:bind
        "j"   'next-line
        "k"   'previous-line
        "g g" 'beginning-of-buffer
        "G"   'end-of-buffer
        "g r" '("rescan" . diff-review-refresh)))

    ;;; A file under review
    (:keymap diff-review-file-mode-map
      (:bind :state normal
        "] h" '("next hunk" . diff-review-next-hunk)
        "[ h" '("previous hunk" . diff-review-previous-hunk)
        "] t" '("next thread" . diff-review-next-comment)
        "[ t" '("previous thread" . diff-review-previous-comment)))))

;;; .
(provide 'hel-collection-diff-review)
;;; hel-collection-diff-review.el ends here
