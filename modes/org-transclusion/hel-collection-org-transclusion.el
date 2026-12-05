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
;;        (also <return>, in case another active map binds it)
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
;; upstream "C-c C-c".  Pasted text must take the transclusion's text
;; properties, as upstream "C-y" (`org-transclusion-live-sync-paste')
;; does; otherwise exiting live-sync leaves it behind as a stray copy.
;; So "p" / "P" (normal state) are wrapped, and "C-y" is bound for
;; Emacs state, where Hel's global map shadows it.
;;
;;; Code:

(require 'hel-collection)

(hel-collection-setup org-transclusion
  (:after-load
    (:keymap org-transclusion-map
      (:unbind
        "e" "g" "d" "C-d" "P" "D" "o" "O")
      ;; Keep these two lists in sync (only "i" differs).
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
        "Z Z"  'org-transclusion-live-sync-exit
        "p"    'hel-collection-org-transclusion-paste-after
        "P"    'hel-collection-org-transclusion-paste-before)
      (:bind :state emacs
        "C-y"  'org-transclusion-live-sync-paste))))

;;; Commands

(declare-function org-transclusion-live-sync-start "org-transclusion")

;; i
(defun hel-collection-org-transclusion-live-sync-insert ()
  "Start live-sync on the transclusion at point and enter insert state."
  (interactive)
  (when (org-transclusion-live-sync-start)
    (hel-insert-state 1)))

(defun hel-collection-org-transclusion--paste-and-inherit (paste-fn &rest args)
  "Call PASTE-FN with ARGS, then let the pasted text inherit properties.
Each inserted stretch gets the text properties of the transcluded
character before it (or after it, at the start of the transclusion),
like `insert-and-inherit' in `org-transclusion-live-sync-paste'."
  (let* ((ranges nil)
         (track (lambda (beg end _len)
                  (when (< beg end)
                    (push (cons (copy-marker beg) (copy-marker end))
                          ranges)))))
    (add-hook 'after-change-functions track nil t)
    (unwind-protect
        (apply paste-fn args)
      (remove-hook 'after-change-functions track t))
    (with-silent-modifications
      (pcase-dolist (`(,beg . ,end) ranges)
        (when-let* ((from (cond ((and (> beg (point-min))
                                      (get-text-property (1- beg) 'org-transclusion-type))
                                 (1- beg))
                                ((get-text-property end 'org-transclusion-type)
                                 end))))
          (add-text-properties beg end (text-properties-at from)))
        (set-marker beg nil)
        (set-marker end nil)))))

;; p
(hel-define-command hel-collection-org-transclusion-paste-after (arg)
  "Like `hel-paste-after', but the text joins the live-sync transclusion."
  :multiple-cursors t
  (interactive "*P")
  (hel-collection-org-transclusion--paste-and-inherit #'hel-paste-after arg))

;; P
(hel-define-command hel-collection-org-transclusion-paste-before ()
  "Like `hel-paste-before', but the text joins the live-sync transclusion."
  :multiple-cursors t
  (interactive "*")
  (hel-collection-org-transclusion--paste-and-inherit #'hel-paste-before))

;;; .
(provide 'hel-collection-org-transclusion)
;;; hel-collection-org-transclusion.el ends here
