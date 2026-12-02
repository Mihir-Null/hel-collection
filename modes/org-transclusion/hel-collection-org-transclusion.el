;;; hel-collection-org-transclusion.el --- Hel bindings for org-transclusion -*- lexical-binding: t -*-
;;; Commentary:
;;
;; `org-transclusion-map' is a text-property keymap active only on
;; transcluded (read-only) text, where it takes precedence over Hel state
;; keymaps. Its single-letter keys are harmless there, except "g", which
;; shadows Hel's whole "g" prefix ("g p", "g x", "g d", ...).
;;
;; Free "g" and follow the collection key conventions: refresh moves to
;; "g r", and "i" enters the editable sub-mode (live-sync). Upstream keys
;; "e", "d", "o", "O", "P", "D" and "C-d" are kept.
;;
;;; Code:

(require 'hel-collection)

(hel-collection-setup org-transclusion
  (:after-load
    (:keymap org-transclusion-map
      (:unbind
        "g")    ; `org-transclusion-refresh'
      (:bind
        "g r"  'org-transclusion-refresh
        "i"    'org-transclusion-live-sync-start))))

(provide 'hel-collection-org-transclusion)
;;; hel-collection-org-transclusion.el ends here
