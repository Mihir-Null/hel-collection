;;; hel-collection-pdf-tools.el --- Hel bindings for PDF Tools -*- lexical-binding: t -*-
;;; Commentary:
;;
;; `pdf-view-mode' is an image viewer: there is no text to put a cursor in,
;; so it stays in Emacs state (as `image-mode' does in Hel) and gets
;; Hel-style motions on top of its own keys.
;;
;;; Code:

(require 'hel-collection)

;;; Document

(defvar-keymap hel-collection-pdf-view-local-leader-map
  :doc "Local leader keymap for PDF buffers, bound to \",\".
Add your own keys to it with `keymap-set'.")

(hel-collection-setup pdf-view
  ;; Filled here rather than in the `defvar-keymap', which is evaluated only
  ;; once: this way `hel-collection-reload-file' rebuilds the keymap.  Not
  ;; with `:bind', because `hel-collection-key-denylist' is not meant for
  ;; the keys under a local leader.
  (:keymap hel-collection-pdf-view-local-leader-map
    (define-keymap :keymap hel-collection-pdf-view-local-leader-map
      "a" 'pdf-annot-list-annotations
      "h" 'pdf-annot-add-highlight-markup-annotation
      "u" 'pdf-annot-add-underline-markup-annotation
      "s" 'pdf-annot-add-strikeout-markup-annotation
      "n" 'pdf-annot-add-text-annotation
      "o" 'pdf-occur
      "t" 'pdf-outline
      "m" 'pdf-view-midnight-minor-mode
      "T" 'pdf-view-themed-minor-mode))
  (:after-load
    (:initial-state pdf-view-mode emacs)
    (:keymap pdf-view-mode-map
      (:bind :state emacs
        ;; Lines and pages
        "j"   'pdf-view-next-line-or-next-page
        "k"   'pdf-view-previous-line-or-previous-page
        "h"   'image-backward-hscroll
        "l"   'image-forward-hscroll
        "C-j" 'pdf-view-next-page-command     ; also "n"
        "C-k" 'pdf-view-previous-page-command ; also "p"
        "g g" 'pdf-view-first-page
        "G"   'pdf-view-last-page
        "g p" 'pdf-view-goto-page
        "g l" 'pdf-view-goto-label
        "g t" 'pdf-outline                    ; table of contents
        ;; Hel scrolling keys, made page-aware. `image-mode' versions
        ;; inherited from Hel stop at the page edge.
        "C-d" 'pdf-view-scroll-up-or-next-page
        "C-u" 'pdf-view-scroll-down-or-previous-page
        "C-f" 'pdf-view-next-page-command
        "C-b" 'pdf-view-previous-page-command
        "C-e" 'pdf-view-next-line-or-next-page
        "C-y" 'pdf-view-previous-line-or-previous-page
        ;; History of jumps (links, outline, search), as in Info
        "C-o"   'pdf-history-backward
        "C-<i>" 'pdf-history-forward
        ;; Search: pdf-isearch takes over Isearch in PDF buffers.
        "/"   'isearch-forward
        "?"   'isearch-backward
        ;; Selection
        "y"   'pdf-view-kill-ring-save
        "<escape>" 'pdf-view-deactivate-region
        ;; Fit
        "z w" 'pdf-view-fit-width-to-window   ; also "W"
        "z h" 'pdf-view-fit-height-to-window  ; also "H"
        "z p" 'pdf-view-fit-page-to-window    ; also "P"
        ;; <local-leader>
        "," hel-collection-pdf-view-local-leader-map))))

;;; Outline (table of contents)

(hel-collection-setup pdf-outline
  (:after-load
    (:initial-state pdf-outline-buffer-mode normal)
    (:keymap pdf-outline-buffer-mode-map
      (:bind :state normal
        "RET" 'pdf-outline-follow-link
        "M-RET" 'pdf-outline-follow-link-and-quit
        "o"   'pdf-outline-display-link
        "."   'pdf-outline-move-to-current-page
        "z u" 'pdf-outline-up-heading
        "q"   'quit-window))))

;;; Search results

(hel-collection-setup pdf-occur
  (:after-load
    (:keymap pdf-occur-buffer-mode-map
      (:bind :state emacs
        "j"   'next-line
        "k"   'previous-line
        "g g" 'beginning-of-buffer
        "G"   'end-of-buffer
        "o"   'pdf-occur-view-occurrence))))

;;; Annotation list

(hel-collection-setup pdf-annot
  (:after-load
    (:keymap pdf-annot-list-mode-map
      (:bind :state emacs
        "j"   'next-line
        "k"   'previous-line
        "g g" 'beginning-of-buffer
        "G"   'end-of-buffer))))

(provide 'hel-collection-pdf-tools)
;;; hel-collection-pdf-tools.el ends here
