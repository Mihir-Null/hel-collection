;;; hel-collection-org-edna.el --- Hel bindings for org-edna -*- lexical-binding: t -*-
;;; Commentary:
;;
;; `org-edna-edit' opens a buffer to edit BLOCKER and TRIGGER properties.
;; Finish and abort it with the collection's usual "Z Z" / "Z Q".
;;
;;; Code:

(require 'hel-collection)

(hel-collection-setup org-edna
  (:after-load
    (:keymap org-edna-edit-map
      (:bind :state normal
        "Z Z"  'org-edna-edit-finish
        "Z Q"  'org-edna-edit-abort))))

(provide 'hel-collection-org-edna)
;;; hel-collection-org-edna.el ends here
