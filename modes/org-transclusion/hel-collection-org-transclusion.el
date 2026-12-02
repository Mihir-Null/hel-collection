;;; hel-collection-org-transclusion.el --- Hel bindings for org-transclusion -*- lexical-binding: t -*-
;;; Commentary:
;;
;; `org-transclusion-map' is a text-property keymap active only on
;; transcluded (read-only) text, where it takes precedence over Hel state
;; keymaps. Upstream puts single-letter commands there ("g", "d", "o",
;; "e", ...), which shadow Hel keys, the whole "g" prefix included.
;;
;; Remap it to Hel conventions instead:
;;
;;   RET  open source in another window      (upstream "o")
;;   g d  go to source, like go-to-definition (upstream "O")
;;   g r  refresh                             (upstream "g")
;;   i    edit source in place (live-sync)    (upstream "e")
;;   <    promote transcluded subtree         (upstream "P")
;;   >    demote transcluded subtree          (upstream "D")
;;
;; Remove and detach (upstream "d", "C-d") are left to the local leader
;; of helheim-org-transclusion, so "d" can't drop a transclusion by
;; accident.
;;
;; In the live-sync overlay, "Z Z" (normal state) finishes editing, like
;; upstream "C-c C-c".
;;
;;; Code:

(require 'hel-collection)

(hel-collection-setup org-transclusion
  (:after-load
    (:keymap org-transclusion-map
      (:unbind
        "e" "g" "d" "C-d" "P" "D" "o" "O")
      (:bind
        "RET"  'org-transclusion-open-source
        "g d"  'org-transclusion-move-to-source
        "g r"  'org-transclusion-refresh
        "i"    'org-transclusion-live-sync-start
        "<"    'org-transclusion-promote-subtree
        ">"    'org-transclusion-demote-subtree))
    (:keymap org-transclusion-live-sync-map
      (:bind :state normal
        "Z Z"  'org-transclusion-live-sync-exit))))

(provide 'hel-collection-org-transclusion)
;;; hel-collection-org-transclusion.el ends here
