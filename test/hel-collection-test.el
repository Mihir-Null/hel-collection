;;; hel-collection-test.el --- Smoke tests for hel-collection -*- lexical-binding: t -*-
;;; Commentary:
;;
;; Run with test/run.sh.
;;
;; The tests load every mode file whose target package is available and
;; check that each key hel-collection bound ends up on something Emacs
;; can run: a command, a keymap or a keyboard macro.  That catches keys
;; bound to commands a package has renamed or removed, and to functions
;; that are not interactive.
;;
;;; Code:

(require 'ert)
(require 'cl-lib)
(require 'dash)
(require 'hel)
(require 'hel-collection)

;;; Environment

(defvar hel-collection-test-deps (getenv "HEL_DEPS")
  "Elpaca builds directory the target packages are taken from.")

(defun hel-collection-test--load-autoloads ()
  "Load the autoloads of every package in `hel-collection-test-deps'.
Commands that mode files bind are often autoloaded from a library other
than the one named by the feature."
  (when (and hel-collection-test-deps
             (file-directory-p hel-collection-test-deps))
    (dolist (file (file-expand-wildcards
                   (expand-file-name "*/*-autoloads.el"
                                     hel-collection-test-deps)))
      (unless (member (file-name-base file)
                      '("hel-autoloads" "hel-collection-autoloads"))
        (ignore-errors (load file nil t))))))

(hel-collection-test--load-autoloads)

;;; Helpers

(defun hel-collection-test--features (mode)
  "Return the features named by the `hel-collection-setup' forms of MODE."
  (with-temp-buffer
    (insert-file-contents (hel-collection--mode-file mode))
    (let (features)
      (while (re-search-forward "^(hel-collection-setup +\\([^ \n)]+\\)" nil t)
        (push (intern (match-string 1)) features))
      (nreverse features))))

(defun hel-collection-test--keymaps (mode)
  "Return the keymap symbols MODE's mode file names."
  (gethash (file-truename (hel-collection--mode-file mode))
           hel-collection--file-keymaps))

(defun hel-collection-test--flatten (keymap)
  "Return an alist (KEY-DESCRIPTION . DEFINITION) of all keys in KEYMAP.
Prefix keys are descended into; parent keymaps are not."
  (let (result (seen (list keymap)))
    (cl-labels
        ((walk (map prefix)
           (map-keymap-internal
            (lambda (event def)
              (let ((key (vconcat prefix (vector event))))
                ;; A definition may be wrapped as (STRING . DEFN).
                (while (and (consp def) (stringp (car def)))
                  (setq def (cdr def)))
                (cond ((and (keymapp def) (not (symbolp def)))
                       (unless (memq def seen)
                         (push def seen)
                         (walk def key)))
                      (t (push (cons (key-description key) def) result)))))
            map)))
      (walk keymap []))
    result))

;; Some commands cannot be made `fboundp' in a batch session: a library
;; may refuse to load without its external helper (pdf-tools), or define
;; the command lazily (`agent-shell-clear-buffer').  For those, a
;; definition in the package's source is accepted instead.
(defun hel-collection-test--defined-in-source-p (symbol)
  "Return non-nil if a library on `load-path' defines SYMBOL.
Only libraries whose name is a prefix of SYMBOL's name are searched."
  (let ((name (symbol-name symbol))
        (re (format "^ *(\\(?:cl-\\)?def[a-z-]+\\*? +#?'?%s[ \n)]"
                    (regexp-quote (symbol-name symbol)))))
    (cl-loop for i from (length name) downto 3
             for library = (and (or (= i (length name))
                                    (eq (aref name i) ?-))
                                (locate-library
                                 (concat (substring name 0 i) ".el")))
             thereis (and library
                          (with-temp-buffer
                            (insert-file-contents library)
                            (re-search-forward re nil t))))))

(defun hel-collection-test--package-installed-p (symbol)
  "Return non-nil if a library that could define SYMBOL is on `load-path'.
That is a library whose name is a prefix of SYMBOL's name."
  (let ((name (symbol-name symbol)))
    (cl-loop for i from (length name) downto 3
             thereis (and (or (= i (length name))
                              (eq (aref name i) ?-))
                          (locate-library (substring name 0 i))))))

(defun hel-collection-test--runnable-p (def keymap-symbol)
  "Return non-nil if DEF is a valid key definition.
KEYMAP-SYMBOL names the keymap it was found in."
  (or (null def)
      (commandp def)
      (keymapp def)
      (stringp def) (vectorp def)     ; keyboard macro
      ;; (menu-item NAME COMMAND . PROPERTIES): check the command.  When
      ;; its package is not installed (`hel-collection-command-or'), check
      ;; what the :filter makes the key run instead.
      (and (eq (car-safe def) 'menu-item)
           (let ((command (nth 2 def))
                 (filter (plist-get (nthcdr 3 def) :filter)))
             (or (hel-collection-test--runnable-p command keymap-symbol)
                 (and filter (symbolp command) (not (fboundp command))
                      (not (hel-collection-test--package-installed-p command))
                      (hel-collection-test--runnable-p
                       (funcall filter command) keymap-symbol)))))
      (and (symbolp def) (not (fboundp def))
           (hel-collection-test--defined-in-source-p def))
      (and (symbolp def) (fboundp def)
           (or (autoloadp (symbol-function def))
               ;; Embark action maps hold plain functions on purpose:
               ;; Embark calls them with the target.  The Collect buffer's
               ;; map is an ordinary mode map.
               (and (string-match-p "\\`embark-.*-map\\'"
                                    (symbol-name keymap-symbol))
                    (not (eq keymap-symbol 'embark-collect-mode-map)))))))

(defun hel-collection-test--bad-bindings (keymap-symbol)
  "Return the keys hel-collection bound in KEYMAP-SYMBOL to non-commands.
Only bindings that differ from the pristine snapshot are checked, so the
package's own bindings do not count."
  (let ((pristine (-some-> (gethash keymap-symbol hel-collection--pristine)
                    (hel-collection-test--flatten))))
    (->> (hel-collection-test--flatten (symbol-value keymap-symbol))
         (-remove (-lambda ((key . def))
                    (or (equal def (cdr (assoc key pristine)))
                        (hel-collection-test--runnable-p def keymap-symbol))))
         (-map (-lambda ((key . def))
                 (list keymap-symbol key def))))))

(defvar hel-collection-test-warnings nil
  "Warnings `display-warning' received while the mode files were applied.")

(defun hel-collection-test--load-all ()
  "Load every mode file, then every target package that is available.
Return the list of features that could not be loaded."
  (let (missing)
    (cl-letf (((symbol-function 'display-warning)
               (lambda (type message &rest _)
                 (when (eq type 'hel-collection)
                   (push message hel-collection-test-warnings)))))
      (hel-collection-init)
      (dolist (mode (hel-collection-modes))
        (dolist (feature (hel-collection-test--features mode))
          (unless (or (featurep feature)
                      (ignore-errors (require feature nil t)))
            (cl-pushnew feature missing)))))
    (nreverse missing)))

(defvar hel-collection-test-missing (hel-collection-test--load-all)
  "Features the mode files target that are not installed here.")

;;; Tests

(ert-deftest hel-collection-test-mode-files-load ()
  "Every shipped mode has a mode file, and at least the built-ins apply."
  (should (memq 'magit (hel-collection-modes)))
  (dolist (mode (hel-collection-modes))
    (should (file-exists-p (hel-collection--mode-file mode))))
  (message "hel-collection-test: target features not available: %s"
           (or hel-collection-test-missing "none"))
  ;; Built-in targets can never be missing.
  (dolist (feature '(outline diff-mode replace grep help info))
    (should-not (memq feature hel-collection-test-missing))))

(ert-deftest hel-collection-test-no-warnings ()
  "Applying the mode files raises no hel-collection warning."
  (should-not hel-collection-test-warnings))

(ert-deftest hel-collection-test-bindings-are-commands ()
  "Every key the mode files bind resolves to a command or a keymap."
  (let (bad checked)
    (dolist (mode (hel-collection-modes))
      (dolist (map (hel-collection-test--keymaps mode))
        (when (and (boundp map) (keymapp (symbol-value map))
                   (gethash map hel-collection--pristine))
          (cl-incf (alist-get mode checked 0))
          (setq bad (-union bad (hel-collection-test--bad-bindings map))))))
    (message "hel-collection-test: checked keymaps of %d modes" (length checked))
    (should (< 10 (length checked)))
    (should-not bad)))

;;;; Core

(defmacro hel-collection-test--with-warnings (var &rest body)
  "Run BODY with hel-collection warnings collected in the list VAR.
`debug-on-error' is off, as in a normal session: ERT turns it on, and
then errors are signaled instead of being reported as warnings."
  (declare (indent 1))
  `(let ((debug-on-error nil) ,var)
     (cl-letf (((symbol-function 'display-warning)
                (lambda (type message &rest _)
                  (when (eq type 'hel-collection)
                    (push message ,var)))))
       ,@body)))

(ert-deftest hel-collection-test-disabled-modes ()
  "`hel-collection-disabled-modes' filters default and explicit modes."
  (let (loaded)
    (cl-letf (((symbol-function 'hel-collection--load-mode-file)
               (lambda (mode) (push mode loaded))))
      (let ((hel-collection-disabled-modes '(isearch ediff)))
        (hel-collection-init)
        (should (memq 'magit loaded))
        (should-not (memq 'isearch loaded))
        (should-not (memq 'ediff loaded))
        (setq loaded nil)
        (hel-collection-init '(grep isearch))
        (should (equal loaded '(grep)))
        (setq loaded nil)
        (hel-collection-init 'ediff)
        (should-not loaded))
      (let ((hel-collection-disabled-modes nil))
        (hel-collection-init 'ediff)
        (should (equal loaded '(ediff)))))))

(ert-deftest hel-collection-test-init-survives-broken-mode ()
  "A mode that fails to load is reported and the others still load."
  (let (loaded)
    (hel-collection-test--with-warnings warnings
      (cl-letf (((symbol-function 'hel-collection--load-mode-file)
                 (lambda (mode)
                   (if (eq mode 'broken)
                       (error "Boom")
                     (push mode loaded)))))
        (hel-collection-init '(broken grep)))
      (should (equal loaded '(grep)))
      (should (= 1 (length warnings)))
      (should (string-match-p "broken" (car warnings)))
      (should (string-match-p "Boom" (car warnings))))))

(defvar hel-collection-test-map (make-sparse-keymap))

(ert-deftest hel-collection-test-after-load-error-is-a-warning ()
  "An error in an `:after-load' body does not escape into the load."
  (hel-collection-test--with-warnings warnings
    (let ((hel-collection-test-map (make-sparse-keymap)))
      (eval '(hel-collection-setup emacs
               (:after-load
                 (:keymap hel-collection-test-map
                   (:bind "a" 'ignore))
                 ;; Unbound keymap: `hel-collection--keymap-set' signals.
                 (:keymap hel-collection-test-no-such-map
                   (:bind "b" 'ignore))))
            t)
      (should (eq 'ignore (keymap-lookup hel-collection-test-map "a")))
      (should (= 1 (length warnings)))
      (should (string-match-p "hel-collection-test-no-such-map"
                              (car warnings))))))

(ert-deftest hel-collection-test-setup-hook-error-is-a-warning ()
  "A broken `hel-collection-setup-hook' function does not break a load.
The warning blames the hook function, not the mode, and the functions
after the broken one still run."
  (hel-collection-test--with-warnings warnings
    (let* ((seen nil)
           (hel-collection-setup-hook
            (list (lambda (&rest _) (error "Hook"))
                  (lambda (feature maps) (push (list feature maps) seen)))))
      (eval '(hel-collection-setup emacs) t)
      (should (equal seen '((emacs nil))))
      (should (= 1 (length warnings)))
      (should (string-match-p "Hook" (car warnings)))
      (should (string-match-p "hel-collection-setup-hook" (car warnings)))
      (should-not (string-match-p "were skipped\\|disabled-modes"
                                  (car warnings))))))

(ert-deftest hel-collection-test-ediff-setup-hook-error ()
  "A broken setup hook function leaves the Ediff session keys in place."
  (require 'ediff)
  (hel-collection-test--with-warnings warnings
    (with-temp-buffer
      (let* ((ediff-mode-map (make-sparse-keymap))
             (ediff-3way-comparison-job nil)
             (seen nil)
             (hel-collection-setup-hook
              (list (lambda (&rest _) (error "Hook"))
                    (lambda (feature _maps) (push feature seen)))))
        (hel-collection-ediff-setup-keys)
        (should (eq 'ediff-next-difference
                    (keymap-lookup
                     (hel-get-nested-hel-keymap ediff-mode-map 'emacs) "j")))
        (should (equal seen '(ediff)))
        (should (= 1 (length warnings)))
        (should (string-match-p "hel-collection-setup-hook" (car warnings)))
        (should-not (string-match-p "were skipped" (car warnings)))))))

(ert-deftest hel-collection-test-key-denylist ()
  "Denied keys, and the keys under a denied prefix, are left alone."
  (let ((hel-collection-test-map (define-keymap "x" 'forward-char))
        (hel-collection-key-denylist '("x" ",")))
    (hel-collection--keymap-set 'hel-collection-test-map
      "x" 'ignore
      ", a" 'ignore
      "y" 'ignore)
    (should (eq 'forward-char (keymap-lookup hel-collection-test-map "x")))
    (should-not (keymap-lookup hel-collection-test-map ","))
    (should (eq 'ignore (keymap-lookup hel-collection-test-map "y")))))

(ert-deftest hel-collection-test-restore-keeps-foreign-global-bindings ()
  "Restoring a protected keymap undoes only hel-collection's own edits."
  (should (memq 'global-map hel-collection-restore-protected-keymaps))
  ;; The isearch mode file has unbound these.
  (should-not (keymap-lookup global-map "C-s"))
  (should-not (keymap-lookup search-map "M-."))
  (keymap-set global-map "<f5> <f5>" #'ignore)
  (unwind-protect
      (progn
        (hel-collection-restore 'global-map)
        (hel-collection-restore 'search-map)
        (should (eq 'ignore (keymap-lookup global-map "<f5> <f5>")))
        (should (eq 'isearch-forward (keymap-lookup global-map "C-s")))
        (should (eq 'isearch-forward-thing-at-point
                    (keymap-lookup search-map "M-.")))
        (should (eq 'eww-search-words (keymap-lookup search-map "M-w"))))
    (keymap-unset global-map "<f5>" t)
    ;; Reapply, for the tests that run after this one.
    (hel-collection-reload-file (hel-collection--mode-file 'isearch)))
  (should-not (keymap-lookup global-map "C-s"))
  (should-not (keymap-lookup search-map "M-.")))

(ert-deftest hel-collection-test-reload-keeps-other-files-bindings ()
  "Reloading a mode file reapplies the files that share its keymaps."
  ;; help-map is edited by both the help and the isearch mode files.
  (should-not (keymap-lookup help-map "C-s"))
  (hel-collection-reload-file (hel-collection--mode-file 'help))
  (should-not (keymap-lookup help-map "C-s"))
  (should (eq 'describe-face (keymap-lookup help-map "F"))))

;;;; Mode files

(ert-deftest hel-collection-test-terminal-keys ()
  "Keys bound as function keys are also reachable in a terminal."
  (dolist (map '(outline-mode-map outline-minor-mode-map))
    (let ((normal (hel-get-nested-hel-keymap (symbol-value map) 'normal)))
      (should (eq 'outline-cycle (keymap-lookup normal "z TAB")))
      (should (eq 'outline-cycle (keymap-lookup normal "z <tab>")))
      (should (eq 'outline-insert-heading (keymap-lookup normal "z RET")))))
  (dolist (map '(hel-agent-shell-local-leader-map
                 hel-agent-shell-viewport-view-local-leader-map))
    (let ((tab (keymap-lookup (symbol-value map) "TAB")))
      (should tab)
      (should (eq tab (keymap-lookup (symbol-value map) "<tab>")))
      ;; Without agent-shell its commands are not defined.
      (unless (memq 'agent-shell hel-collection-test-missing)
        (should (commandp tab))))))

(defvar git-rebase-comment-re)
(defvar git-rebase-show-instructions)
(declare-function hel-collection-git-rebase-mode-show-keybindings
                  "hel-collection-magit")

(defun hel-collection-test--rebase-help (text &optional show)
  "Return TEXT after the git-rebase help rewriter has run on it.
SHOW is the value of `git-rebase-show-instructions'."
  (with-temp-buffer
    (insert text)
    (let ((comment-start "#")
          (git-rebase-comment-re "^#")
          (git-rebase-show-instructions show))
      (hel-collection-git-rebase-mode-show-keybindings))
    (buffer-string)))

(ert-deftest hel-collection-test-git-rebase-help-keeps-todo ()
  "The rebase help rewriter never deletes the todo list."
  (skip-unless (featurep 'git-rebase))
  (let ((translated "pick 1234567 one\npick 89abcde two\n\n# Befehle:\n# p, pick\n")
        (english "pick 1234567 one\npick 89abcde two\n\n# Rebase a..b onto c\n#\n# Commands:\n# p, pick <commit> = use commit\n"))
    ;; No \"Commands:\" marker: leave the buffer alone.
    (should (equal translated (hel-collection-test--rebase-help translated t)))
    (should (equal "pick 1234567 one\n"
                   (hel-collection-test--rebase-help "pick 1234567 one\n" t)))
    ;; Instructions turned off.
    (should (equal english (hel-collection-test--rebase-help english nil)))
    ;; The normal case: the todo stays, the help shows our keys.
    (let ((result (hel-collection-test--rebase-help english t)))
      (should (string-prefix-p
               "pick 1234567 one\npick 89abcde two\n\n# Rebase a..b onto c\n#\n# Commands:\n"
               result))
      (should (string-match-p "^# p +pick <commit>" result))
      (should (string-match-p "^# M-j / M-k +rearrange commits" result))
      (should (string-match-p "^# Z Z +proceed rebase" result))
      (should (string-match-p "^# Z Q +abort rebase" result))
      ;; \"i\" is `undefined' in the rebase keymap, so it is not advertised.
      (should-not (string-match-p "switch to normal state" result))
      (should-not (string-match-p "p, pick" result)))))

(defvar ediff-mode-map)
(defvar ediff-diff-options)
(defvar ediff-split-window-function)
(defvar ediff-3way-comparison-job)
(defvar hel-collection-ediff-defaults)
(declare-function hel-collection-ediff-setup-keys "hel-collection-ediff")
(declare-function hel-collection-ediff--apply-defaults "hel-collection-ediff")

(ert-deftest hel-collection-test-ediff-respects-user-options ()
  "The Ediff mode file presets only options the user has not set."
  (require 'ediff)
  ;; No more unconditional \"-w\".
  (should (equal "" ediff-diff-options))
  (should (eq 'split-window-horizontally ediff-split-window-function))
  (let ((ediff-split-window-function 'split-window-vertically)) ; standard
    (let ((hel-collection-ediff-defaults nil))
      (hel-collection-ediff--apply-defaults)
      (should (eq 'split-window-vertically ediff-split-window-function)))
    (hel-collection-ediff--apply-defaults)
    (should (eq 'split-window-horizontally ediff-split-window-function)))
  (let ((ediff-split-window-function 'my-split)) ; set by the user
    (hel-collection-ediff--apply-defaults)
    (should (eq 'my-split ediff-split-window-function))))

(ert-deftest hel-collection-test-ediff-keys ()
  "Ediff session keys honour the denylist and run the setup hook."
  (require 'ediff)
  (with-temp-buffer
    (let* ((ediff-mode-map (make-sparse-keymap))
           (ediff-3way-comparison-job nil)
           (hel-collection-key-denylist '("d"))
           (seen nil)
           (hel-collection-setup-hook
            (list (lambda (feature keymaps &rest _)
                    (push (list feature keymaps) seen)))))
      (hel-collection-ediff-setup-keys)
      (let ((map (hel-get-nested-hel-keymap ediff-mode-map 'emacs)))
        (should (eq 'ediff-next-difference (keymap-lookup map "j")))
        (should (eq 'ediff-copy-A-to-B (keymap-lookup map "l")))
        (should-not (keymap-lookup map "d"))
        (should (commandp (keymap-lookup map "C-d"))))
      (should (equal seen '((ediff (ediff-mode-map))))))))

(ert-deftest hel-collection-test-diff-mode-read-only-keys ()
  "In a read-only diff buffer the Normal state editing keys drive the diff."
  (skip-unless (boundp 'diff-mode-read-only-map))
  (with-temp-buffer
    (insert "--- a/f\n+++ b/f\n@@ -1 +1 @@\n-a\n+b\n")
    (diff-mode)
    (hel-local-mode 1)
    (should (eq hel-state 'normal))
    (read-only-mode 1)
    (hel-update-active-keymaps)
    (should (eq 'diff-hunk-kill (key-binding "d")))
    (should (eq 'diff-file-kill (key-binding "D")))
    (should (eq 'diff-undo (key-binding "u")))
    (should (eq 'diff-kill-ring-save (key-binding "y")))
    (should (eq 'diff-revert-and-kill-hunk (key-binding ",d")))
    (should (eq 'diff-goto-source (key-binding "go")))
    ;; Writable: the keys are Hel's again.
    (read-only-mode -1)
    (hel-update-active-keymaps)
    (should-not (eq 'diff-hunk-kill (key-binding "d")))
    (should (eq 'diff-hunk-kill (key-binding ",d")))))

(defvar occur-edit-mode-map)
(defvar xref--xref-buffer-mode-map)

(ert-deftest hel-collection-test-escape-or ()
  "Escape leaves an edit mode only when there is nothing to dismiss."
  (let ((map (define-keymap
               "<escape>" (hel-collection-escape-or 'occur-cease-edit))))
    (with-temp-buffer
      (insert "text")
      (should (eq 'occur-cease-edit (keymap-lookup map "<escape>")))
      (let ((transient-mark-mode t))
        (set-mark (point-min))
        (should (region-active-p))
        ;; Falls through to `hel-normal-state-escape'.
        (should-not (keymap-lookup map "<escape>"))
        (deactivate-mark)
        (should (eq 'occur-cease-edit (keymap-lookup map "<escape>"))))))
  ;; The same through the real key lookup, in an `occur-edit-mode' buffer.
  (with-temp-buffer
    (insert "text")
    (occur-edit-mode)
    (hel-local-mode 1)
    (hel-normal-state)
    (hel-update-active-keymaps)
    (should (eq 'occur-cease-edit (key-binding (kbd "<escape>"))))
    (let ((transient-mark-mode t))
      (set-mark (point-min))
      (should (eq 'hel-normal-state-escape (key-binding (kbd "<escape>"))))))
  (should-not (keymap-lookup
               (hel-get-nested-hel-keymap occur-edit-mode-map 'normal)
               "Z Q"))
  (should (eq 'xref-revert-buffer
              (keymap-lookup xref--xref-buffer-mode-map "g r")))
  (should (eq 'xref-goto-xref
              (keymap-lookup xref--xref-buffer-mode-map "g o"))))

(ert-deftest hel-collection-test-command-or ()
  "Keys for optional packages fall back when the command is missing."
  (let ((map (define-keymap
               "a" (hel-collection-command-or 'hel-collection-test-no-such-command
                                              'describe-symbol)
               "b" (hel-collection-command-or 'hel-collection-test-no-such-command)
               "c" (hel-collection-command-or 'ignore 'describe-symbol))))
    (should (eq 'describe-symbol (keymap-lookup map "a")))
    (should-not (keymap-lookup map "b"))
    (should (eq 'ignore (keymap-lookup map "c"))))
  (should (commandp (keymap-lookup help-map "s"))))

;;;; vui

(defvar vui-mode-map)
(defvar hel-collection-vui-field-state)
(declare-function vui-forward "vui")
(declare-function widget-field-at "wid-edit")

(defvar hel-collection-test-vui-clicks 0)

(defun hel-collection-test--vui-buffer ()
  "Mount a small vui component and return its buffer.
It shows a line of text, a button and an editable field."
  ;; `eval' keeps vui's macros out of the way when vui is not installed.
  (eval '(progn
           (vui-defcomponent hel-collection-test-vui ()
             :state ((name ""))
             :render
             (vui-fragment
              (vui-text "Header")
              (vui-newline)
              (vui-button "Click"
                :on-click (lambda () (cl-incf hel-collection-test-vui-clicks)))
              (vui-newline)
              (vui-text "Name: ")
              (vui-field :value name :size 10
                         :on-change (lambda (v) (vui-set-state :name v)))
              (vui-newline)
              (vui-text "Footer")))
           (vui-mount (vui-component 'hel-collection-test-vui)
                      "*hel-collection-test-vui*" t))
        t)
  (get-buffer "*hel-collection-test-vui*"))

(defun hel-collection-test--command (command)
  "Call COMMAND as the command loop would, as far as Hel is concerned."
  (call-interactively command)
  (run-hooks 'post-command-hook)
  (hel-update-active-keymaps))

;;; Local leader maps

(ert-deftest hel-collection-test-named-leader-maps ()
  "The Info local leader is a named keymap users can extend."
  (require 'info)
  (should (keymapp hel-collection-info-local-leader-map))
  (should (eq hel-collection-info-local-leader-map
              (keymap-lookup (hel-get-nested-hel-keymap Info-mode-map 'normal)
                             ","))))

(ert-deftest hel-collection-test-reload-rebuilds-leader-map ()
  "`hel-collection-reload-file' rebuilds a named local leader keymap.
The keymap comes back as the mode file defines it, in the same object:
a key the file no longer has is gone, a changed one is as in the file."
  (require 'info)
  (let ((map hel-collection-info-local-leader-map))
    (keymap-set map "X" #'ignore)       ; as if deleted from the file
    (keymap-set map "t" #'ignore)       ; as if edited in the file
    (hel-collection-reload-file (hel-collection--mode-file 'info))
    (should (eq map hel-collection-info-local-leader-map))
    (should-not (keymap-lookup map "X"))
    (should (eq 'Info-toc (keymap-lookup map "t")))
    (should (eq map (keymap-lookup
                     (hel-get-nested-hel-keymap Info-mode-map 'normal)
                     ",")))))

(ert-deftest hel-collection-test-leader-map-ignores-denylist ()
  "The keys under a local leader are not subject to the key denylist."
  (require 'info)
  (let ((hel-collection-key-denylist '("t")))
    (unwind-protect
        (progn
          (hel-collection-reload-file (hel-collection--mode-file 'info))
          (should (eq 'Info-toc
                      (keymap-lookup hel-collection-info-local-leader-map
                                     "t"))))
      (let ((hel-collection-key-denylist nil))
        (hel-collection-reload-file (hel-collection--mode-file 'info))))))

(ert-deftest hel-collection-test-vui ()
  "vui buffers start in Emacs state and their widget keys work with Hel."
  (skip-unless (require 'vui nil t))
  (should (memq 'vui (hel-collection-modes)))
  (let ((buffer (hel-collection-test--vui-buffer))
        (hel-collection-vui-field-state 'normal))
    (unwind-protect
        (with-current-buffer buffer
          (should (derived-mode-p 'vui-mode))
          (hel-local-mode 1)
          (hel-update-active-keymaps)
          (should (eq hel-state 'emacs))
          (goto-char (point-min))
          ;; Outside of widgets.
          (should (eq 'next-line (key-binding "j")))
          (should (eq 'previous-line (key-binding "k")))
          (should (eq 'vui-quit (key-binding "q")))
          (should (eq 'vui-refresh (key-binding "gr")))
          (should (eq 'beginning-of-buffer (key-binding "gg")))
          (should (eq 'vui-forward (key-binding (kbd "TAB"))))
          (should (eq 'vui-forward (key-binding (kbd "<tab>"))))
          (should (eq 'vui-backward (key-binding (kbd "<backtab>"))))
          (should (eq 'vui-forward (key-binding (kbd "C-j"))))
          (should (eq 'vui-backward (key-binding (kbd "C-k"))))
          ;; On the button: RET activates it, in a terminal as well.
          (hel-collection-test--command #'vui-forward)
          (should (looking-at-p "\\[Click\\]"))
          (should (eq hel-state 'emacs))
          (should (eq 'push-button (key-binding (kbd "RET"))))
          (should (eq 'vui-forward (key-binding (kbd "TAB"))))
          (setq hel-collection-test-vui-clicks 0)
          (call-interactively (key-binding (kbd "RET")))
          (should (= 1 hel-collection-test-vui-clicks))
          ;; In the field: Normal state, the widget keys still work.
          (hel-collection-test--command #'vui-forward)
          (should (widget-field-at (point)))
          (should (eq hel-state 'normal))
          (should (eq 'hel-insert (key-binding "i")))
          (should (eq 'vui-forward (key-binding (kbd "TAB"))))
          (should (eq 'vui-backward (key-binding (kbd "<backtab>"))))
          (should (eq 'vui-field-activate (key-binding (kbd "RET"))))
          (hel-insert-state 1)
          (hel-update-active-keymaps)
          (should (eq 'self-insert-command (key-binding "q")))
          (should (eq 'self-insert-command (key-binding "g")))
          (should (eq 'vui-forward (key-binding (kbd "TAB"))))
          (hel-normal-state 1)
          ;; Leaving the field returns to Emacs state.
          (hel-collection-test--command #'vui-forward)
          (should-not (widget-field-at (point)))
          (should (eq hel-state 'emacs))
          ;; Normal state entered by hand is left alone.
          (goto-char (point-min))
          (hel-normal-state 1)
          (run-hooks 'post-command-hook)
          (should (eq hel-state 'normal))
          (hel-emacs-state 1)
          ;; Opting out.
          (setq hel-collection-vui-field-state nil)
          (hel-collection-test--command #'vui-forward)
          (hel-collection-test--command #'vui-forward)
          (should (widget-field-at (point)))
          (should (eq hel-state 'emacs))
          (should (eq 'self-insert-command (key-binding "j"))))
      (kill-buffer buffer))))

(provide 'hel-collection-test)
;;; hel-collection-test.el ends here
