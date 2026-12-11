;;; hel-collection.el --- Hel bindings for third-party packages -*- lexical-binding: t -*-
;;
;; Copyright © 2026 Yuriy Artemyev
;;
;; Author: Yuriy Artemyev <anuvyklack@gmail.com>
;; Maintainer: Yuriy Artemyev <anuvyklack@gmail.com>
;; Version: 0.2.0
;; Homepage: https://github.com/helheim-emacs/hel-collection
;; Package-Requires: ((emacs "29.1") (dash "2.19.1") (hel "0.12.0"))
;;
;; This file is not part of GNU Emacs.
;;
;;; Commentary:
;;
;; Keybindings for third-party and built-in Emacs packages to use them with Hel.
;; Bindings are written directly into the package's own keymap, instead of Hel
;; Emacs state so they show up in `describe-mode' (<F1> m) as real,
;; native bindings.
;;
;;; Code:

(require 'cl-lib)
(require 'dash)
(require 'hel)

(defgroup hel-collection nil
  "Hel keybindings for third-party packages."
  :group 'hel
  :prefix "hel-collection-")

(defcustom hel-collection-setup-hook nil
  "Abnormal hook run after a `hel-collection-setup' form has been applied.
This is the place to run code once a feature has loaded and after
hel-collection has finished its setup. Bind keys in this hook if you
want your bindings survive the mode file reloading.

Each function is called with (FEATURE KEYMAPS &rest _).
KEYMAPS is the list of keymap symbols the form touched.
The `&rest _' is required for forward compatibility.

An error in one of the functions is reported as a warning that names
the function.  It does not stop the feature from loading, nor the
functions after it from running.  Set `debug-on-error' to get
a backtrace."
  :type 'hook)

(defcustom hel-collection-disabled-modes nil
  "Modes `hel-collection-init' must skip.
A list of mode names as returned by `hel-collection-modes', i.e. the
names of the directories under `modes', for example:

    (setopt hel-collection-disabled-modes \='(isearch ediff))

The option is read when `hel-collection-init' runs, so set it before
that call.  It filters both the default list of every shipped mode and
an explicit MODES argument.  Changing it later does not undo the
bindings of a mode that has already been set up."
  :type '(repeat (symbol :tag "Mode")))

(defun hel-collection--locate-base-dir (file)
  "Return the directory holding hel-collection's `modes' directory.
FILE is the path hel-collection was loaded from."
  (when file
    (let ((source (concat (file-name-sans-extension file) ".el")))
      (->> (list file source (file-truename source))
           (-map #'file-name-directory)
           (-uniq)
           (-first (lambda (dir)
                     (file-directory-p (expand-file-name "modes" dir))))))))

(defvar hel-collection--base-dir
  (hel-collection--locate-base-dir (or load-file-name buffer-file-name))
  "The directory hel-collection's mode files are loaded relative to.
Mode files live under `modes' below it and are loaded by path rather
than through `load-path', to not overpopulate it.")

;;; Filters

(defcustom hel-collection-key-denylist nil
  "Keys hel-collection must not touch.
A list of key descriptions in the format `key-valid-p' accepts, for
example (\"SPC\" \"C-c\").  A denied key is neither bound nor unbound, in
any keymap and any Hel state, and denying a prefix key such as \",\"
denies every key sequence under it.

The list is consulted at the moment a key is bound, that is when the
target package loads.  Set it before `hel-collection-init' is called
and before the packages are loaded; changing it later has no effect on
bindings that have already been made.

Not covered: keys inside the nested keymaps a mode file binds as
a whole (for example the keys under a local leader \",\" — deny \",\"
itself instead), and the keys of Transient menus."
  :type '(repeat key))

(defun hel-collection--keys-conflict-p (key1 key2)
  "Return non-nil if key sequences KEY1 and KEY2 conflict.
Two keys conflict when one is a prefix of the other, so that denying
a prefix key suppresses everything under it."
  (let* ((k1 (key-parse key1))
         (k2 (key-parse key2))
         (n (min (length k1)
                 (length k2))))
    (equal (substring k1 0 n)
           (substring k2 0 n))))

(defun hel-collection--key-allowed-p (key)
  "Return non-nil if hel-collection may touch KEY."
  (not (-any? (lambda (k) (hel-collection--keys-conflict-p k key))
              hel-collection-key-denylist)))

;;; The pristine snapshot

(defvar hel-collection--pristine (make-hash-table :test 'eq)
  "KEYMAP-SYMBOL -> KEYMAP-COPY of the keymap as it was before we touched it.")

(defvar hel-collection-restore-protected-keymaps
  '(global-map help-map search-map)
  "Keymaps `hel-collection-restore' must not reset wholesale.
These keymaps are shared by all of Emacs and hold the user's own
bindings.  Restoring them from a snapshot would drop every key bound
after hel-collection was set up, so for them only hel-collection's own
edits are undone, one key at a time.")

(defvar hel-collection--edits nil
  "Log of hel-collection's edits to the protected keymaps, newest first.
Each element is (KEYMAP-SYMBOL STATE KEY OLD-DEFINITION).
See `hel-collection-restore-protected-keymaps'.")

(defun hel-collection--snapshot (keymap-symbol)
  "Record the pristine state of KEYMAP-SYMBOL, once."
  (unless (gethash keymap-symbol hel-collection--pristine)
    (puthash keymap-symbol (copy-keymap (symbol-value keymap-symbol))
             hel-collection--pristine)))

(defun hel-collection--log-edits (keymap-symbol states keys)
  "Remember the current definitions of KEYS in KEYMAP-SYMBOL.
STATES is a list of Hel states, or (nil) for the keymap itself.  KEYS is
a list of key descriptions that are about to be rebound."
  (let ((keymap (symbol-value keymap-symbol)))
    (dolist (state states)
      (let ((map (if state
                     (hel-get-nested-hel-keymap keymap state t)
                   keymap)))
        (dolist (key keys)
          (let ((old (and map (keymap-lookup map key))))
            (push (list keymap-symbol state key
                        ;; A number means KEY is longer than a bound prefix.
                        (if (numberp old) nil old))
                  hel-collection--edits)))))))

(defun hel-collection--undo-edits (keymap-symbol)
  "Undo the logged edits to KEYMAP-SYMBOL, newest first."
  (let ((keymap (symbol-value keymap-symbol)))
    (pcase-dolist (`(,symbol ,state ,key ,old) hel-collection--edits)
      (when (eq symbol keymap-symbol)
        (if state
            (hel-keymap-set keymap :state state key old)
          (hel-keymap-set keymap key old))))
    (setq hel-collection--edits
          (--remove (eq (car it) keymap-symbol) hel-collection--edits))))

(defun hel-collection--restore (keymap-symbol)
  "Restore KEYMAP-SYMBOL to its pristine state, in place.
For the keymaps in `hel-collection-restore-protected-keymaps' only undo
hel-collection's own edits."
  (cond
   ((not (boundp keymap-symbol)))
   ((memq keymap-symbol hel-collection-restore-protected-keymaps)
    (hel-collection--undo-edits keymap-symbol))
   (t
    (when-let* ((pristine (gethash keymap-symbol hel-collection--pristine)))
      ;; Use `setcdr' instead of `setq' to keep the original object rather
      ;; then allocate the new one.
      (setcdr (symbol-value keymap-symbol)
              (cdr (copy-keymap pristine)))))))

;;;###autoload
(defun hel-collection-restore (&optional keymap-symbol)
  "Undo hel-collection's changes, restoring keymaps to their pristine state.
With no argument, restore every keymap hel-collection has snapshotted.
With a prefix argument, prompt for a single KEYMAP-SYMBOL to restore.

This is a development tool.  A keymap is reset to the copy taken just
before hel-collection first touched it, so EVERY binding made in it
since then is dropped — not only hel-collection's, but also the ones
you, your configuration or other packages added.  The exception are the
keymaps in `hel-collection-restore-protected-keymaps' (`global-map',
`help-map', `search-map'): there only the keys hel-collection itself
changed are put back.

To have your own bindings survive a restore followed by a reload, make
them in `hel-collection-setup-hook'."
  (interactive
   (list (when current-prefix-arg
           (let (symbols)
             (maphash (lambda (k _v) (push k symbols))
                      hel-collection--pristine)
             (intern (completing-read "Restore keymap: " symbols nil t))))))
  (if keymap-symbol
      (hel-collection--restore keymap-symbol)
    (maphash (lambda (k _v) (hel-collection--restore k))
             hel-collection--pristine)))

;;; Binding

(defun hel-collection--keymap-set (keymap-symbol &rest args)
  "Bind KEY to DEFINITION in the keymap named by KEYMAP-SYMBOL.
KEYMAP-SYMBOL should be a symbol, not keymap itself. All other arguments
are the same as for `hel-keymap-set'.

\(fn KEYMAP-SYMBOL [:state STATE] &rest [KEY DEFINITION]...)"
  (declare (indent defun))
  (-let* ((keymap (if (boundp keymap-symbol)
                      (symbol-value keymap-symbol)
                    (error "hel-collection: keymap `%s' is not bound"
                           keymap-symbol)))
          ((kwargs . keys) (hel-split-keyword-args args)))
    (setq keys (->> keys
                    (-partition 2)
                    (-filter (-lambda ((key _))
                               (hel-collection--key-allowed-p key)))
                    (-flatten-n 1)))
    (when keys
      (when (memq keymap-symbol hel-collection-restore-protected-keymaps)
        (hel-collection--log-edits keymap-symbol
                                   (or (ensure-list (plist-get kwargs :state))
                                       '(nil))
                                   (-map #'car (-partition 2 keys))))
      (apply #'hel-keymap-set keymap (append kwargs keys)))))

;;; Helpers for mode files

(defun hel-collection--escape-filter (command)
  "Return COMMAND unless `hel-normal-state-escape' has something to clear.
That is an extending selection, an active region or search highlighting."
  (unless (or (bound-and-true-p hel--extend-selection)
              (region-active-p)
              (bound-and-true-p hel-search--session))
    command))

(defun hel-collection-escape-or (command)
  "Return a definition for the <escape> key that leaves a mode with COMMAND.
For the editable sub-modes (wgrep, `occur-edit-mode', ...) whose
convention is that Escape in Normal state leaves the mode.  While there
is a selection or search highlighting to dismiss, the key keeps its
usual meaning, `hel-normal-state-escape'; only a further Escape runs
COMMAND.  \\[describe-key] and which-key show COMMAND itself."
  `(menu-item "" ,command :filter hel-collection--escape-filter))

(defun hel-collection-command-or (command &optional fallback)
  "Return a key definition that runs COMMAND if it is available.
For commands of packages hel-collection does not depend on.  When
COMMAND is not defined at the time the key is pressed, the key runs
FALLBACK instead, or is unbound if FALLBACK is nil."
  `(menu-item "" ,command
              :filter ,(lambda (cmd) (if (fboundp cmd) cmd fallback))))

;;; Error isolation

(defun hel-collection--current-mode ()
  "Return the name of the mode file being loaded, or nil."
  (when-let* ((file load-file-name)
              (base (file-name-base file))
              ((string-prefix-p "hel-collection-" base)))
    (intern (string-remove-prefix "hel-collection-" base))))

(defun hel-collection--warn (mode feature err)
  "Warn that setting up FEATURE on behalf of MODE failed with ERR."
  (display-warning
   'hel-collection
   (format "Mode `%s': error while setting up `%s': %s
Its remaining key bindings were skipped.  Set `debug-on-error' for a backtrace,
or add `%s' to `hel-collection-disabled-modes'."
           (or mode feature) feature (error-message-string err)
           (or mode feature))
   :error))

(defun hel-collection--eval-after-load (feature function)
  "Call FUNCTION once FEATURE is loaded, turning errors into warnings.
An error in an `eval-after-load' form would otherwise propagate into the
`require' that loaded FEATURE and abort the loading of the user's
configuration."
  (let ((mode (hel-collection--current-mode)))
    (with-eval-after-load feature
      (condition-case-unless-debug err
          (funcall function)
        (error (hel-collection--warn mode feature err))))))

(defun hel-collection--run-setup-hook (feature maps)
  "Run `hel-collection-setup-hook' with the arguments FEATURE and MAPS.
An error in one of its functions is shown as a warning that names the
function; the functions after it still run.  It is not reported as a
failure of the mode file, whose bindings are in place by now."
  (run-hook-wrapped
   'hel-collection-setup-hook
   (lambda (function)
     (condition-case-unless-debug err
         (funcall function feature maps)
       (error
        (display-warning
         'hel-collection
         (format "Error in %s on `hel-collection-setup-hook', called for `%s': %s
The key bindings of `%s' itself are in place.  Set `debug-on-error' for
a backtrace."
                 (if (symbolp function)
                     (format "`%s'" function)
                   "an anonymous function")
                 feature (error-message-string err) feature)
         :error)))
     ;; nil, so that `run-hook-wrapped' goes on to the next function.
     nil)))

;;; The expander

(defvar hel-collection--feature nil
  "Feature of the `hel-collection-setup' form being expanded.
Bound only during macro expansion.")

(defvar hel-collection--keymaps nil
  "Keymap symbols established by the enclosing `:keymap' form.
Bound only during macro expansion.")

(defvar hel-collection--snapshotted nil
  "Keymaps that already got a `hel-collection--snapshot' call in this form.
Bound only during macro expansion.")

(defvar hel-collection--touched nil
  "Every keymap the `hel-collection-setup' form being expanded names.
Reported to `hel-collection-setup-hook' and recorded for reloading.
Bound only during macro expansion.")

(defvar hel-collection-macros nil
  "Alist of (KEYWORD . EXPANDER) used as a `macroexpand-all' environment.")

(defun hel-collection--expand (body)
  "Expand hel-collection's keywords in BODY, a list of forms."
  (macroexpand-all (macroexp-progn body)
                   (append hel-collection-macros
                           macroexpand-all-environment)))

(defun hel-collection--binding-maps (keyword)
  "Return the keymaps KEYWORD binds into, or signal if there are none."
  (or hel-collection--keymaps
      (error "hel-collection: `%s' outside a `:keymap' form" keyword)))

(setf (alist-get :after-load hel-collection-macros)
      (lambda (&rest body)
        ;; Returned unexpanded on purpose: `macroexpand-all' keeps walking
        ;; its own output, so the body is expanded for us.  Only a keyword
        ;; that establishes context has to expand its body itself.
        `(hel-collection--eval-after-load ',hel-collection--feature
                                          (lambda () ,@body))))

(setf (alist-get :keymap hel-collection-macros)
      (lambda (keymap &rest body)
        (let ((maps (ensure-list keymap)))
          (unless (-all-p #'symbolp maps)
            (error "hel-collection: `:keymap' takes a symbol or a list of them, got %S" keymap))
          (let ((fresh (-difference maps hel-collection--snapshotted)))
            (cl-callf append hel-collection--touched maps)
            (cl-callf append hel-collection--snapshotted fresh)
            (macroexp-progn
             (append (-map (lambda (map) `(hel-collection--snapshot ',map))
                           fresh)
                     (list (let ((hel-collection--keymaps maps))
                             (hel-collection--expand body)))))))))

(setf (alist-get :bind hel-collection-macros)
      (lambda (&rest args)
        (-let [((&plist :state) . bindings) (hel-split-keyword-args args)]
          (unless (cl-evenp (length bindings))
            (error "hel-collection: odd number of KEY/DEFINITION arguments in `:bind'"))
          (macroexp-progn
           (-map (lambda (map)
                   `(hel-collection--keymap-set ',map
                      ,@(if state (list :state `',(hel-unquote state)))
                      ,@bindings))
                 (hel-collection--binding-maps :bind))))))

(setf (alist-get :unbind hel-collection-macros)
      (lambda (&rest args)
        (-let [((&plist :state) . keys) (hel-split-keyword-args args)]
          (macroexp-progn
           (-map (lambda (map)
                   `(hel-collection--keymap-set ',map
                      ,@(if state (list :state `',(hel-unquote state)))
                      ,@(-mapcat (lambda (key) (list key nil)) keys)))
                 (hel-collection--binding-maps :unbind))))))

(setf (alist-get :initial-state hel-collection-macros)
      (lambda (mode state)
        `(hel-set-initial-state ',(hel-unquote mode) ',(hel-unquote state))))

;;;###autoload
(defmacro hel-collection-setup (feature &rest body)
  "Configure FEATURE.

A form in BODY whose car is one of the keywords below is expanded in
place, at any depth: the body is walked by `macroexpand-all', so a
keyword nested inside a `when', a `let' or a `with-eval-after-load'
expands just as one written at the top of BODY does.  Data behind
`quote' is left alone.  Any other form is plain imperative Lisp and is
passed through untouched.

The keywords:

  (:after-load BODY...)
      Evaluate BODY once FEATURE has been loaded.  An error in BODY is
      shown as a warning instead of being signaled, so that it cannot
      break the loading of FEATURE.

  (:keymap KEYMAP BODY...)
      KEYMAP is an unquoted keymap symbol, or an unquoted list of them.
      Each `:bind' or `:unbind' in BODY binds into every KEYMAP named.

  (:bind [:state STATE] KEY DEFINITION...)
      Bind KEYs to DEFINITIONs in the enclosing `:keymap'.
      See `hel-keymap-set' for arguments.

  (:unbind [:state STATE] KEY...)
      Remove KEY from the enclosing `:keymap'.

  (:initial-state MODE STATE)
      Enter MODE in the Hel STATE, via `hel-set-initial-state'.

\(fn FEATURE &rest BODY)"
  (declare (indent 1)
           (debug (symbolp &rest sexp)))
  (let* ((hel-collection--feature feature)
         (hel-collection--keymaps nil)
         (hel-collection--snapshotted nil)
         (hel-collection--touched nil)
         (expansion (hel-collection--expand body))
         (maps (-uniq hel-collection--touched)))
    `(progn
       (hel-collection--record-keymaps ',maps)
       ,@(macroexp-unprogn expansion)
       (hel-collection--eval-after-load
        ',feature
        (lambda () (hel-collection--run-setup-hook ',feature ',maps))))))

(put :after-load    'lisp-indent-function 0)
(put :keymap        'lisp-indent-function 1)
(put :bind          'lisp-indent-function 'defun)
(put :unbind        'lisp-indent-function 'defun)
(put :initial-state 'lisp-indent-function 'defun)

;;; Mode files

(defun hel-collection--modes-dir ()
  "Return hel-collection's `modes' directory.
Signal an error if it could not be located."
  (or (and hel-collection--base-dir
           (expand-file-name "modes" hel-collection--base-dir))
      (error "hel-collection: cannot locate the `modes' directory next to %s"
             (or load-file-name buffer-file-name "hel-collection.el"))))

(defun hel-collection--mode-file (mode)
  "Return the path of MODE's mode file."
  (expand-file-name (format "%s/hel-collection-%s.el" mode mode)
                    (hel-collection--modes-dir)))

(defun hel-collection-modes ()
  "Return the list of modes shipped with hel-collection."
  (->> (directory-files (hel-collection--modes-dir)
                        nil directory-files-no-dot-files-regexp)
       (-map #'intern)
       (-filter (lambda (mode)
                  (file-exists-p (hel-collection--mode-file mode))))))

(defun hel-collection--load-mode-file (mode)
  "Load MODE's mode file.
This only registers `with-eval-after-load' forms; nothing is bound yet,
unless the target package is already loaded."
  (let ((file (hel-collection--mode-file mode)))
    (if (file-exists-p file)
        (load (file-name-sans-extension file) nil t)
      (error "No mode file for `%s'" mode))))

;;;###autoload
(cl-defun hel-collection-init (&optional (modes (hel-collection-modes)))
  "Enable Hel bindings for MODES, defaulting to every shipped mode file.
MODES is a mode symbol or a list of them.  Modes listed in
`hel-collection-disabled-modes' are skipped.

A mode file that fails to load is reported as a warning naming the
mode; the remaining modes are still set up."
  (dolist (mode (-difference (ensure-list modes)
                             hel-collection-disabled-modes))
    (condition-case-unless-debug err
        (hel-collection--load-mode-file mode)
      (error
       (display-warning
        'hel-collection
        (format "Mode `%s' could not be loaded: %s"
                mode (error-message-string err))
        :error)))))

;;; Development reload

(defvar hel-collection--file-keymaps (make-hash-table :test 'equal)
  "FILE -> the keymaps the `hel-collection-setup' forms in FILE name.
Filled at load time by `hel-collection--record-keymaps', which every
expansion calls, and read by `hel-collection-reload-file' to know what to
restore.")

(defun hel-collection--record-keymaps (maps)
  "Record that the file currently being loaded names MAPS.
Every `hel-collection-setup' expansion opens with a call to this, which
runs while `load-file-name' still names the mode file.  The key is the
`.el' truename, so loading the source and loading the byte-compiled file
land on the same entry."
  (when-let* ((file (or load-file-name buffer-file-name))
              (key (file-truename
                    (concat (file-name-sans-extension file) ".el"))))
    (puthash key
             (-union (gethash key hel-collection--file-keymaps) maps)
             hel-collection--file-keymaps)))

;;;###autoload
(defun hel-collection-reload-file (&optional file)
  "Reapply all keybindings defined in FILE.

Restore the original versions of all keymaps modified by FILE from their
snapshots, then reapply all keybinding changes. This also removes any
keybindings that were deleted from the source file but are still present
in the active keymaps.  Other mode files that bind keys in the same
keymaps are reloaded as well, so their bindings are not lost.

This function is intended for development, so you do not need to restart
Emacs after editing keybindings.  Like `hel-collection-restore', it
drops every binding made in those keymaps by anything other than
hel-collection (see there); bindings made in `hel-collection-setup-hook'
are reapplied."
  (interactive (list buffer-file-name))
  (let* ((file (file-truename
                (or file buffer-file-name
                    (error "hel-collection: no file to reload"))))
         (maps (gethash file hel-collection--file-keymaps))
         (files (list file)))
    ;; Mode files sharing a keymap with FILE (e.g. `help-map') lose their
    ;; bindings in the restore as well.  Reload them too, in the order
    ;; `hel-collection-init' loads them.
    (maphash (lambda (other other-maps)
               (when (and (-intersection maps other-maps)
                          (file-exists-p other))
                 (cl-pushnew other files :test #'equal)))
             hel-collection--file-keymaps)
    (-each maps #'hel-collection--restore)
    (-each (sort files #'string<) #'load-file)))

;;; .
(provide 'hel-collection)
;;; hel-collection.el ends here
