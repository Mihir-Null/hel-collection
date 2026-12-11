;;; hel-collection-diff-mode.el --- Hel bindings for Diff mode -*- lexical-binding: t -*-
;;; Commentary:
;;; Code:

(require 'hel-collection)

(hel-collection-setup diff-mode
  (:initial-state 'diff-mode 'normal)
  (:after-load
    ;; Diff buffers start in Normal state (see above), where plain
    ;; bindings on letters are shadowed by Hel's editing commands, so
    ;; everything is bound for Normal state.  The plain bindings are kept
    ;; for those who switch to Emacs state.
    (:keymap diff-mode-shared-map
      (:unbind "k" "K")
      (:bind
        "d"    'diff-hunk-kill   ; "k"
        "D"    'diff-file-kill)) ; "K"
    ;;
    (:keymap diff-mode-map
      (:bind
        "C-j"  'diff-hunk-next
        "C-k"  'diff-hunk-prev)
      (:bind :state normal
        "[ ["  'diff-file-prev
        "] ]"  'diff-file-next
        "g r"  'diff-refresh-hunk
        "g o"  'diff-goto-source
        ", +"  'diff-refine-hunk
        ", ~"  'diff-reverse-direction
        ", %"  'diff-apply-buffer
        ", a"  'diff-apply-hunk
        ", A"  'diff-add-change-log-entries-other-window
        ", e"  'diff-ediff-patch
        ", d"  'diff-hunk-kill
        ", D"  'diff-file-kill
        ", n"  'diff-restrict-view
        ", s"  'diff-split-hunk
        ", t"  'diff-test-hunk
        ", o"  'diff-goto-source ;; other-window
        ", w"  'diff-ignore-whitespace-hunk
        ;; unified view is defualt
        ", >"  'diff-unified->context
        ", <"  'diff-context->unified
        ;; "g f"  'next-error-follow-minor-mode
        ))
    ;;
    ;; `diff-mode-read-only-map' is active while the diff buffer is
    ;; read-only, which is the usual case (`diff-mode-read-only').  There
    ;; the editing keys of Normal state are of no use, so they can drive
    ;; the diff.  In a writable diff buffer they keep their Hel meaning.
    (when (<= 31 emacs-major-version)
      (:keymap diff-mode-read-only-map ; Emacs 31
        (:bind
          "y"    'diff-kill-ring-save ; Emacs 31
          "u"    'diff-undo
          ", d"  'diff-revert-and-kill-hunk)
        (:bind :state normal
          "d"    'diff-hunk-kill
          "D"    'diff-file-kill
          "y"    'diff-kill-ring-save
          "u"    'diff-undo
          ", d"  'diff-revert-and-kill-hunk)))))

(provide 'hel-collection-diff-mode)
;;; hel-collection-diff-mode.el ends here
