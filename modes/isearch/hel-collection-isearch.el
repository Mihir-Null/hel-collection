;;; hel-collection-isearch.el --- Disable Isearch -*- lexical-binding: t -*-
;;; Commentary:
;;
;; This module unbinds Isearch keys. Isearch doesn't play well with multiple
;; cursors so Hel ships its own search.
;;
;;; Code:

(require 'hel-collection)

(hel-collection-setup isearch
  (:after-load
    (:keymap global-map
      (:unbind
        "C-s"     ;; `isearch-forward'
        "C-M-s"   ;; `isearch-forward-regexp'
        "C-r"     ;; `isearch-backward'
        "C-M-r")) ;; `isearch-backward-regexp'
    (:keymap search-map
      (:unbind
        "w"       ;; `isearch-forward-word'
        "_"       ;; `isearch-forward-symbol'
        "."       ;; `isearch-forward-symbol-at-point'
        "M-.")    ;; `isearch-forward-thing-at-point'
      ;; Drop the whole ESC (Meta) submap of `search-map'.  As long as
      ;; it exists — even empty, as `(27 keymap)' — hel-leader treats
      ;; "m" and "g" after the search prefix as its Meta and Ctrl-Meta
      ;; modifiers and the commands on those keys are out of reach.
      ;;
      ;; NOTE: This also removes the other Meta keys under "M-s", in
      ;; stock Emacs that is "M-s M-w" (`eww-search-words').  To keep
      ;; them add "ESC" to `hel-collection-key-denylist'.
      (:unbind "ESC"))
    (:keymap help-map
      (:unbind "C-s")))) ;; `search-forward-help-for-help'

(hel-collection-setup embark
  (:after-load
    (:keymap embark-general-map
      (:unbind
        "C-s"   ;; `embark-isearch-forward'
        "C-r")) ;; `embark-isearch-backward'
    (:keymap embark-collect-mode-map
      (:unbind "s")))) ;; `isearch-forward'

(provide 'hel-collection-isearch)
;;; hel-collection-isearch.el ends here
