;;; hel-collection-org-transclusion.el --- Hel bindings for org-transclusion -*- lexical-binding: t -*-
;;; Commentary:
;;
;; `org-transclusion-map' is a text-property keymap active only on
;; transcluded (read-only) text. Upstream puts single-letter commands
;; there ("g", "d", "o", "e", ...).  Hel state keymaps outrank a
;; text-property keymap, but Hel also collects the state maps nested in
;; every active keymap, the text-property one included.  So the keys
;; below are bound both plainly (Emacs state) and for Hel normal state.
;;
;; Remap it to Hel conventions:
;;
;;   RET  open source in another window      (upstream "o")
;;        (also <return>: in a GUI Org binds <return> to `org-return')
;;   g d  go to source, like go-to-definition (upstream "O")
;;   g r  refresh                             (upstream "g")
;;   i    edit source in place (live-sync)    (upstream "e");
;;        in normal state it also enters insert state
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
        "RET"       'org-transclusion-open-source
        "<return>"  'org-transclusion-open-source
        "g d"       'org-transclusion-move-to-source
        "g r"       'org-transclusion-refresh
        "i"         'org-transclusion-live-sync-start
        "<"         'org-transclusion-promote-subtree
        ">"         'org-transclusion-demote-subtree)
      (:bind :state normal
        "RET"       'org-transclusion-open-source
        "<return>"  'org-transclusion-open-source
        "g d"       'org-transclusion-move-to-source
        "g r"       'org-transclusion-refresh
        "i"         'hel-collection-org-transclusion-live-sync-insert
        "<"         'org-transclusion-promote-subtree
        ">"         'org-transclusion-demote-subtree))
    (:keymap org-transclusion-live-sync-map
      (:bind :state normal
        "Z Z"  'org-transclusion-live-sync-exit))))

;;; Commands

(declare-function org-transclusion-live-sync-start "org-transclusion")

;; i
(defun hel-collection-org-transclusion-live-sync-insert ()
  "Start live-sync on the transclusion at point and enter insert state."
  (interactive)
  (when (org-transclusion-live-sync-start)
    (hel-insert-state 1)))

;;; .
(provide 'hel-collection-org-transclusion)
;;; hel-collection-org-transclusion.el ends here
