;;; hel-collection-org-noter.el --- Hel bindings for Org-noter -*- lexical-binding: t -*-
;;; Commentary:
;;
;; Org-noter's own keys (`i' insert note, `M-n'/`M-p' sync pages,
;; `C-M-n'/`C-M-p' sync notes, `q' end session) keep working. This adds
;; Hel-style "] / [" pairs. In the notes buffer it binds only keys that
;; Hel's normal state and Helheim's Org keys leave free.
;;
;;; Code:

(require 'hel-collection)

(hel-collection-setup org-noter-core
  (:after-load
    ;; Document buffer: Emacs state, see hel-collection-pdf-tools.
    (:keymap org-noter-doc-mode-map
      (:bind :state emacs
        "I"   'org-noter-insert-precise-note ; also "M-i"
        "] p" 'org-noter-sync-next-page-or-chapter
        "[ p" 'org-noter-sync-prev-page-or-chapter
        "] n" 'org-noter-sync-next-note
        "[ n" 'org-noter-sync-prev-note
        "g n" 'org-noter-sync-current-note))
    ;; Notes buffer: normal state, where "] p" is a paragraph motion.
    (:keymap org-noter-notes-mode-map
      (:bind :state normal
        "] n" 'org-noter-sync-next-note
        "[ n" 'org-noter-sync-prev-note))))

(provide 'hel-collection-org-noter)
;;; hel-collection-org-noter.el ends here
