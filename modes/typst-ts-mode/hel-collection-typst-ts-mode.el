;;; hel-collection-typst-ts-mode.el --- Hel bindings for typst-ts-mode -*- lexical-binding: t -*-
;;; Commentary:
;;
;; Heading navigation follows `markdown-ts-mode' in Helheim: C-j / C-k
;; between headings, z-prefixed keys for the outline. Compile, watch and
;; preview commands live under the `,' local leader.
;;
;; The compile and watch output buffers use `typst-ts-compilation-mode',
;; which inherits `compilation-mode-map', so the `compile' mode file
;; already covers them.
;;
;;; Code:

(require 'hel-collection)

(hel-collection-setup typst-ts-mode
  (:after-load
    (:keymap typst-ts-mode-map
      (:bind :state normal
        "C-j"   'outline-next-heading
        "C-k"   'outline-previous-heading
        "z u"   'outline-up-heading
        "z C-j" 'outline-forward-same-level
        "z C-k" 'outline-backward-same-level
        "z '"   'typst-ts-edit-indirect
        ;; Local leader
        ", c"   '("compile" . typst-ts-compile)
        ", C"   '("compile and open" . typst-ts-compile-and-preview)
        ", w"   '("watch" . typst-ts-watch-mode)
        ", m"   '("set main file" . typst-ts-main-file-ask)
        ", o"   '("open output" . typst-ts-preview)
        ", p"   '("live preview" . typst-preview-mode)
        ", j"   '("jump to preview" . typst-preview-send-position)
        ", s"   '("insert symbol" . typst-ts-editing-symbol-picker)
        ", l"   '("insert link" . typst-ts-mc-insert-link)
        ", r"   '("renumber list" . typst-ts-editing-item-list-renumber)
        ", g"   '("open thing at point" . typst-ts-mc-open-at-point))
      (:bind
        "C-c t m" '("show/hide rendered math" . typst-overlay-mode)))))

;;; .
(provide 'hel-collection-typst-ts-mode)
;;; hel-collection-typst-ts-mode.el ends here
