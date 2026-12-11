;;; hel-collection-magit.el --- Hel bindings for Magit -*- lexical-binding: t -*-
;;; Commentary:
;;; Code:

(require 'hel-collection)

;;; Common keys

(hel-collection-setup magit
  (:after-load
    ;; `magit-mode-map' is the common parent keymap for all other Magit keymaps.
    (:keymap magit-mode-map
      (:unbind "g" "z")
      (:bind :state (emacs normal)
        "C-w p" 'magit-toggle-buffer-lock)
      (:bind
        "C-<return>" 'magit-visit-thing
        "M-<return>" 'magit-visit-thing
        "M-RET"      'magit-visit-thing ; what a terminal sends
        "RET"     'magit-visit-thing
        "M-TAB"   'magit-dired-jump
        "M-<tab>" 'magit-section-cycle-diffs
        "+"       'magit-diff-more-context
        "-"       'magit-diff-less-context
        "0"       'magit-diff-default-context
        ;; Use the default Hel Emacs commands instead of `magit-next-line'
        ;; and `magit-previous-line', because they are surprisingly slow and
        ;; make little sense, since we have toggle selection on "v".
        "j"       'next-line
        "k"       'previous-line
        "g g"     'beginning-of-buffer
        "G"       'end-of-buffer
        ;;
        "a"       'magit-cherry-apply
        "A"       'magit-cherry-pick
        "b"       'magit-branch
        "B"       'magit-bisect
        "c"       'magit-commit
        "C"       'magit-clone
        "d"       'magit-delete-thing
        "D"       'magit-file-untrack
        ", d"     'magit-diff
        ", D"     'magit-diff-refresh
        "e"       'magit-ediff-dwim
        "E"       'magit-ediff
        "f"       'magit-fetch
        "F"       'magit-pull
        "g r"     'magit-refresh-all
        "h"       'magit-dispatch
        "H"       'magit-describe-section
        ;; "i"       'hel-collection-magit-text-mode
        "i"       'magit-gitignore
        ", i"     'magit-gitignore
        "I"       'magit-init
        "l"       'magit-log
        "L"       'magit-log-refresh
        "m"       'magit-merge
        "M"       'magit-remote
        "n"       'magit-show-refs
        "N"       'magit-cherry
        "o"       'magit-submodule
        "O"       'magit-subtree
        "p"       'magit-push
        "q"       'magit-mode-bury-buffer
        "Q"       'magit-git-command
        "r"       'magit-rebase
        "R"       'magit-file-rename
        "s"       'magit-stage-files
        "S"       'magit-stage-modified
        "t"       'magit-tag
        "T"       'magit-notes
        "u"       'magit-unstage-files
        "U"       'magit-unstage-all
        "v"       'hel-collection-magit-toggle-selection
        "<escape>" 'hel-normal-state-escape
        ", v"     'magit-revert-no-commit
        ", V"     'magit-revert
        "w"       'magit-am
        "W"       'magit-patch
        "x"       'magit-reset-quickly
        "X"       'magit-reset
        "y"       'magit-copy-section-value
        "Y"       'magit-copy-buffer-revision
        ", z"     'magit-worktree
        "Z"       'magit-stash
        "!"       'magit-run
        ">"       'magit-sparse-checkout
        ";"       'magit-git-command
        "?"       'magit-dispatch
        "$"       'magit-process-buffer
        "%"       'magit-worktree
        ;; "/"       'magit-status-quick
        ", ,"     'magit-display-repository-buffer ;; counterpart to "SPC ,"
        ", ?"     'magit-describe-section
        ", e"     'magit-edit-thing
        ", o"     'magit-browse-thing
        ", y"     'magit-copy-thing ;; it seams it does nothing currently
        "g n"     'magit-next-reference
        "g p"     'magit-previous-reference
        "g N"     'magit-previous-reference
        "C-c C-c" 'magit-dispatch))
    ;;
    ;; Repeat keymap
    (:keymap magit-reference-navigation-repeat-map
      (:unbind "r")
      (:bind
        "n"  'magit-next-reference
        "p"  'magit-previous-reference
        "N"  'magit-previous-reference))))

;;; Magit status buffer

(hel-collection-setup magit-status
  (:after-load
    (:keymap magit-status-mode-map
      (:unbind "j")
      (:bind
        "/"  'magit-status-jump)))) ;; "j"

;;; Magit diff

(hel-collection-setup magit-diff
  (:after-load
    (:keymap magit-diff-mode-map
      (:unbind "j")
      (:bind
        "C-o"    'magit-go-backward
        "C-<i>"  'magit-go-forward
        "g d"    'magit-jump-to-diffstat-or-diff ; "j"
        "<remap> <write-file>" 'magit-patch-save))

    ;; `magit-file-section-map' and `magit-hunk-section-map' keymaps are
    ;; inherited from `magit-diff-section-map'.
    (:keymap magit-diff-section-map
      (:unbind "C-j")
      (:bind
        "C-<return>" 'magit-diff-visit-worktree-file
        "M-<return>" 'magit-diff-visit-worktree-file
        "M-RET"      'magit-diff-visit-worktree-file
        ", t"  'magit-diff-trace-definition
        ", e"  'magit-diff-edit-hunk-commit))

    ;; Revision buffer
    (:keymap magit-revision-mode-map
      (:unbind "j")
      (:bind "/" 'magit-revision-jump))))

;;; Magit log

(hel-collection-setup magit-log
  (:after-load
    (:keymap magit-log-mode-map
      (:unbind "j")
      (:bind
        "C-j"    'magit-log-move-to-parent
        "C-o"    'magit-go-backward
        "C-<i>"  'magit-go-forward
        "/"      'magit-log-move-to-revision
        "="      'magit-log-toggle-commit-limit
        "+"      'magit-log-double-commit-limit
        "-"      'magit-log-half-commit-limit
        "q"      'magit-log-bury-buffer))
    ;;
    (:keymap magit-log-select-mode-map
      (:bind
        "Z Z"  'magit-log-select-pick
        "Z Q"  'magit-log-select-quit))
    (put 'magit-log-select-pick :advertised-binding [?Z ?Z])
    (put 'magit-log-select-quit :advertised-binding [?Z ?Q])))

;; magit-reflog-mode-map
;; magit-stashes-mode-map

;;; Blame

(hel-collection-setup magit-blame
  (:after-load
    (:keymap magit-blame-read-only-mode-map
      (:unbind "SPC" "S-SPC" "DEL") ;; "C-m"
      (:bind
        ;; "RET" 'magit-diff-show-or-scroll-up
        "RET"  'magit-show-commit
        "q"    'magit-blame-quit
        ;;
        "j"    'magit-blame-next-chunk
        "k"    'magit-blame-previous-chunk
        "C-j"  'magit-blame-next-chunk-same-commit
        "C-k"  'magit-blame-previous-chunk-same-commit
        ;;
        "p"    'magit-blame-previous-chunk
        "P"    'magit-blame-previous-chunk-same-commit
        "n"    'magit-blame-next-chunk
        "N"    'magit-blame-next-chunk-same-commit
        ;;
        "b"    'magit-blame-addition
        "r"    'magit-blame-removal
        "f"    'magit-blame-reverse
        "B"    'magit-blame
        "v"    '("Cycle view" . magit-blame-cycle-style)
        "y"    '("Copy hash" . magit-blame-copy-hash)
        ", b"  'magit-blame-addition
        ", r"  'magit-blame-removal
        ", f"  'magit-blame-reverse
        ", B"  'magit-blame
        ", v"  '("Cycle view" . magit-blame-cycle-style)
        ", y"  '("Copy hash" . magit-blame-copy-hash)))))

;;; Git commit

(hel-collection-setup git-commit
  (:after-load
    (:keymap git-commit-mode-map
      (:bind :state normal
        "g j"  'git-commit-next-message ;; "M-n"
        "g k"  'git-commit-prev-message ;; "M-p"
        ;; "z j"  'git-commit-next-message
        ;; "z k"  'git-commit-prev-message
        ", j"  'git-commit-search-message-forward
        ", k"  'git-commit-search-message-backward
        ", i"  'git-commit-insert-trailer
        ", s"  'git-commit-save-message
        ", d"  'magit-diff-while-committing
        ", p"  'magit-pop-revision-stack))))

;;; Git rebase

(hel-collection-setup git-rebase
  (:after-load
    (remove-hook 'git-rebase-mode-hook 'git-rebase-mode-show-keybindings)
    (add-hook 'git-rebase-mode-hook 'hel-collection-git-rebase-mode-show-keybindings 90)
    (:keymap git-rebase-mode-map
      (:unbind "SPC" "DEL") ;; "C-m"
      (:bind
        "RET" 'git-rebase-show-commit
        "j"   'forward-line
        "k"   'git-rebase-backward-line
        "M-j" 'git-rebase-move-line-down
        "M-k" 'git-rebase-move-line-up
        "p"   'git-rebase-pick
        "d"   'git-rebase-kill-line ;; or `git-rebase-drop'
        "b"   'git-rebase-break
        "e"   'git-rebase-edit
        "l"   'git-rebase-label
        "m"   'git-rebase-merge
        "M"   'git-rebase-merge-toggle-editmsg
        "s"   'git-rebase-squash
        "S"   'git-rebase-squish
        "f"   'git-rebase-fixup
        "F"   'git-rebase-alter
        "A"   'git-rebase-alter
        "q"   'undefined
        "i"   'undefined
        "v"   'hel-collection-git-rebase-toggle-selection
        "r"   'git-rebase-reword
        "w"   'git-rebase-reword
        "t"   'git-rebase-reset
        "u"   'git-rebase-undo
        "U"   'git-rebase-update-ref
        "x"   'git-rebase-exec
        "y"   'git-rebase-insert
        "n"   'git-rebase-noop
        ;;
        "}"   'forward-paragraph
        "{"   'backward-paragraph
        "] p" 'forward-paragraph
        "[ p" 'backward-paragraph))))

(defun hel-collection-git-rebase-toggle-selection ()
  "Toggle selection."
  (interactive)
  (if (use-region-p)
      (deactivate-mark)
    (set-mark-command nil)))

(defvar git-rebase-comment-re)
(defvar git-rebase-show-instructions)
(defvar git-rebase-mode-map)
(defvar with-editor-mode-map)

(defvar hel-collection-git-rebase-help
  '(((git-rebase-move-line-down git-rebase-move-line-up)
     "rearrange commits")
    (git-rebase-pick   "pick <commit> = use commit")
    (git-rebase-reword "reword <commit> = use commit, but edit the commit message")
    (git-rebase-edit   "edit <commit> = use commit, but stop for amending")
    (git-rebase-squash "squash <commit> = use commit, but meld into previous commit")
    (git-rebase-fixup  "fixup <commit> = use commit, but meld into previous commit,"
                       "                 dropping <commit>'s message")
    (git-rebase-alter  "fixup -C <commit> = use commit, but meld into previous commit,"
                       "                    dropping previous commit's message")
    (git-rebase-squish "fixup -c <commit> = use commit, but meld into previous commit,"
                       "                    dropping previous commit's message, and open the editor")
    (git-rebase-exec   "exec <command> = run command (the rest of the line) using shell")
    (git-rebase-break  "break = stop here (continue rebase later with 'git rebase --continue')")
    (git-rebase-drop   "drop <commit> = remove commit")
    (git-rebase-kill-line "kill the line = remove commit")
    (git-rebase-label  "label <label> = label current HEAD with a name")
    (git-rebase-reset  "reset <label> = reset HEAD to a label")
    (git-rebase-merge  "merge [-C <commit> | -c <commit>] <label> [# <oneline>]"
                       "  create a merge commit using the original merge commit's"
                       "  message (or the oneline, if no original merge commit was"
                       "  specified); use -c <commit> to reword the commit message")
    (git-rebase-update-ref
     "update-ref <ref> = track a placeholder for the <ref> to be updated"
     "                   to this position in the new commits. The <ref> is"
     "                   updated at the end of the rebase")
    (git-rebase-show-commit "show commit in another window")
    (git-rebase-undo        "undo last change")
    (hel-normal-state       "switch to normal state")
    (with-editor-finish     "proceed rebase")
    (with-editor-cancel     "abort rebase"))
  "The key help shown in the comment of a Git rebase buffer.
Each element is (COMMANDS LINE...): COMMANDS is a command or a list of
commands, LINE the description and its continuation lines.  The keys
are looked up when the buffer is set up, so the help follows your own
bindings; an entry whose commands have no key is left out.")

(defun hel-collection--git-rebase-key (command)
  "Return the description of the key that runs COMMAND in a rebase buffer.
A command usually sits on several keys.  Prefer the ones bound after
hel-collection took its snapshot of the keymap — ours and the user's —
to the package's own, and among those the shortest."
  (let* ((pristine (gethash 'git-rebase-mode-map hel-collection--pristine))
         (new-key-p (lambda (key)
                      (not (and pristine
                                (eq command (lookup-key pristine key))))))
         (state-map (hel-get-nested-hel-keymap with-editor-mode-map 'emacs))
         (where-is (lambda (keymap)
                     ;; Menu bar entries are not keys one can type.
                     (--remove (memq (aref it 0) '(menu-bar tool-bar))
                               (where-is-internal command (list keymap)))))
         (keys (or (funcall where-is git-rebase-mode-map)
                   (and state-map (funcall where-is state-map))
                   (funcall where-is with-editor-mode-map))))
    (-some->> (or (-filter new-key-p keys) keys)
      (-map #'key-description)
      (-min-by (lambda (a b) (> (string-width a) (string-width b)))))))

(defun hel-collection--git-rebase-help-lines ()
  "Return the lines of `hel-collection-git-rebase-help' as propertized strings."
  (cl-flet ((key (str)
              (propertize str 'font-lock-face 'help-key-binding))
            (comment (str)
              (propertize str 'font-lock-face 'font-lock-comment-face)))
    (let* ((entries
            (-keep (-lambda ((commands . lines))
                     (let ((keys (-keep #'hel-collection--git-rebase-key
                                        (ensure-list commands))))
                       (when (= (length keys) (length (ensure-list commands)))
                         (cons keys lines))))
                   hel-collection-git-rebase-help))
           (width (->> entries
                       (-map (-lambda ((keys))
                               (string-width (string-join keys " / "))))
                       (-max)
                       (+ 2))))
      (-mapcat
       (-lambda ((keys line . continuation))
         (let ((keys-width (string-width (string-join keys " / "))))
           (cons (concat (mapconcat #'key keys (comment " / "))
                         (comment (make-string (- width keys-width) ?\s))
                         (comment line))
                 (-map (lambda (str)
                         (comment (concat (make-string width ?\s) str)))
                       continuation))))
       entries))))

(defun hel-collection-git-rebase-mode-show-keybindings ()
  "Modify the \"Commands:\" section of the comment Git generates.
Replace that section, which lists Git's one-letter command
abbreviations, with the key bindings in effect (see
`hel-collection-git-rebase-help').

Do nothing when `git-rebase-show-instructions' is nil, or when the
\"Commands:\" line is not found, for example because Git's messages are
translated: the todo list above it must never be touched."
  (let ((inhibit-read-only t)
        (comment (lambda (str)
                   (propertize str 'font-lock-face 'font-lock-comment-face))))
    (save-excursion
      (goto-char (point-min))
      (when (and git-rebase-show-instructions
                 (re-search-forward (concat git-rebase-comment-re
                                            "\\s-+Commands:")
                                    nil t))
        (delete-region (point) (point-max))
        (-> (append
             '("")
             (hel-collection--git-rebase-help-lines)
             (-map comment
                   '(""
                     "These lines can be re-ordered; they are executed from top to bottom."
                     ""
                     "If you remove a line here THAT COMMIT WILL BE LOST."
                     ""
                     "However, if you remove everything, the rebase will be aborted."))
             '(""))
            (string-join (funcall comment (concat "\n" comment-start " ")))
            (insert))))))

;;; With-editor

(hel-collection-setup with-editor
  (:after-load
    (:keymap with-editor-mode-map
      (:bind :state (normal emacs)
        "Z Z"  'with-editor-finish
        "Z Q"  'with-editor-cancel))))

;;; Other

(hel-collection-setup magit-files
  (:after-load
    (:keymap magit-blob-mode-map
      ;; Unset all keys in base keymap to be able to use them in Insert state
      ;; in Ediff in ~{index}~ buffer.
      (:unbind "g" "p" "n" "b" "r" "f" "q")
      (:bind :state normal
        "] ]"  'magit-blob-next
        "[ ["  'magit-blob-previous
        "] v"  'magit-blob-next
        "[ v"  'magit-blob-previous
        ", a"  'magit-blame-addition
        ", r"  'magit-blame-removal
        ", f"  'magit-blame-reverse
        "q"    'magit-bury-or-kill-buffer))))

;;; Transient dispatches

(declare-function transient-suffix-put "transient")

(with-eval-after-load 'magit
  (transient-suffix-put 'magit-dispatch 'magit-worktree :key "%") ;; "Z"
  (transient-suffix-put 'magit-dispatch 'magit-stash    :key "Z") ;; "z"

  (transient-suffix-put 'magit-branch 'magit-branch.<branch>.description :key "D") ;; "d"
  (transient-suffix-put 'magit-branch 'magit-branch-delete               :key "d") ;; "k"

  (transient-suffix-put 'magit-stash    'magit-stash-drop      :key "d") ;; "k"
  (transient-suffix-put 'magit-worktree 'magit-worktree-delete :key "d") ;; "k"

  (transient-suffix-put 'magit-file-dispatch 'magit-blob-previous :key "[") ;; "p"
  (transient-suffix-put 'magit-file-dispatch 'magit-blob-next     :key "]")) ;; "n" ;; `magit-blob-next'

;;; Commands

(defun hel-collection-magit-toggle-selection ()
  "Start a selection at point, or cancel the active one."
  (interactive)
  (if (use-region-p)
      (deactivate-mark)
    (push-mark-command t)))

;; ;; TODO: currently doesn't work
;; (define-minor-mode hel-collection-magit-text-mode
;;   "Switch to `text-mode' in current magit buffer."
;;   :init-value nil
;;   (if hel-collection-magit-text-mode
;;       (progn
;;         (setq-local hel-collection-magit--previous-magit-mode major-mode)
;;         (text-mode))
;;     ;; else
;;     (funcall hel-collection-magit--previous-magit-mode)
;;     (setq-local hel-collection-magit--previous-magit-mode nil)
;;     (magit-refresh))
;;   (hel-switch-to-initial-state))

;;; .
(provide 'hel-collection-magit)
;;; hel-collection-magit.el ends here
