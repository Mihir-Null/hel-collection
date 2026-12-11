;;; hel-collection-xref.el --- Hel bindings for xref -*- lexical-binding: t -*-
;;; Commentary:
;;; Code:

(require 'hel-collection)

(hel-collection-setup xref
  (:after-load
    (:keymap xref--xref-buffer-mode-map
      ;; "g" reverts upstream; free it as a prefix, as in the other list
      ;; modes.
      (:unbind "g")
      (:bind
        "g r"  'xref-revert-buffer
        "o"    'xref-show-location-at-point
        "g o"  'xref-goto-xref
        "Q"    'xref-quit-and-pop-marker-stack

        "n"    'xref-next-line
        "N"    'xref-prev-line ; upstream: `xref-next-group', see "}"

        "C-j"  'xref-next-line
        "C-k"  'xref-prev-line

        "}"    'xref-next-group
        "{"    'xref-prev-group
        "] p"  'xref-next-group
        "[ p"  'xref-prev-group
        "z j"  'xref-next-group
        "z k"  'xref-prev-group))))

(provide 'hel-collection-xref)
;;; hel-collection-xref.el ends here
