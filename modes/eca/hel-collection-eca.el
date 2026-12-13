;;; hel-collection-eca.el --- Hel bindings for ECA -*- lexical-binding: t -*-
;;
;; This file is not part of GNU Emacs.
;;
;;; Commentary:
;;
;; Hel keybindings that integrate it with ECA (Editor Code Assistant).
;; https://github.com/editor-code-assistant/eca-emacs
;;
;; ECA keeps its chat prompt intact by advising the Emacs and Evil
;; deletion commands.  Hel's `D' and insert-state `C-w' delete with
;; `delete-region', which ECA does not guard, so this file confines them
;; to the prompt field the way ECA confines `kill-region'.
;;
;;; Code:

(require 'hel)
(require 'hel-collection)

(declare-function eca-chat--prompt-field-start-point "eca-chat")

;;; Config

;; Chat buffers open with point in the prompt: start ready to type.
(hel-set-initial-state 'eca-chat-mode 'insert)
(hel-set-initial-state 'eca-chat-compose-mode 'insert)

;;; Keybindings

(defvar-keymap hel-collection-eca-chat-local-leader-map
  :doc "<local-leader> in ECA chat buffers."
  ","     '("send prompt" . eca-chat-send-prompt-at-chat)
  "?"     '("menu" . eca-transient-menu)
  "a"     '("select agent" . eca-chat-select-agent)
  "<tab>" '("cycle agent" . eca-chat-cycle-agent)
  "TAB"   '("cycle agent" . eca-chat-cycle-agent)
  "m"     '("select model" . eca-chat-select-model)
  "v"     '("select variant" . eca-chat-select-variant)
  "n"     '("new chat" . eca-chat-new)
  "f"     '("select chat" . eca-chat-select)
  "r"     '("rename chat" . eca-chat-rename)
  "l"     '("clear chat" . eca-chat-clear)
  "s"     '("stop prompt" . eca-chat-stop-prompt)
  "p"     '("repeat prompt" . eca-chat-repeat-prompt)
  "t"     '("timeline" . eca-chat-timeline)
  "y"     '("accept next tool call" . eca-chat-tool-call-accept-next)
  "Y"     '("accept all tool calls" . eca-chat-tool-call-accept-all)
  "x"     '("reject next tool call" . eca-chat-tool-call-reject-next)
  "S"     '("settings" . eca-settings))

(hel-collection-setup eca-chat
  (:after-load
    (:keymap eca-chat-mode-map
      (:bind :state normal
        "] ]" '("next message" . eca-chat-go-to-next-user-message)
        "[ [" '("previous message" . eca-chat-go-to-prev-user-message)
        "C-j" '("next block" . eca-chat-go-to-next-expandable-block)
        "C-k" '("previous block" . eca-chat-go-to-prev-expandable-block)
        "z j" '("next block" . eca-chat-go-to-next-expandable-block)
        "z k" '("previous block" . eca-chat-go-to-prev-expandable-block)
        "z a" '("toggle block" . eca-chat-toggle-expandable-block)
        "] !" '("next chat waiting" . eca-chat-go-to-next-attention)
        "D"   'hel-collection-eca-delete
        ","   hel-collection-eca-chat-local-leader-map)
      (:bind :state insert
        "C-w" 'hel-collection-eca-delete-backward-word))))

(hel-collection-setup eca-workspaces
  (:after-load
    (:keymap eca-workspaces-mode-map
      ;; The dashboard starts in Emacs state and keeps its own letter
      ;; keys; add the Hel line motions it leaves free.
      (:bind
        "j" 'eca-workspaces-next-entry
        "k" 'eca-workspaces-previous-entry
        "J" 'eca-workspaces-next-workspace
        "K" 'eca-workspaces-previous-workspace))))

;;; Commands

(defun hel-collection-eca--call-in-prompt (command &rest args)
  "Call COMMAND with ARGS confined to the ECA prompt field.
Outside the prompt field, ding.  A selection that starts above the
field is cut back to the field start first.  Mirrors
`eca-chat--key-pressed-kill'."
  (let ((start (and (fboundp 'eca-chat--prompt-field-start-point)
                    (eca-chat--prompt-field-start-point))))
    (cond ((null start) (apply #'funcall-interactively command args))
          ((< (point) start) (ding))
          (t (when (and (use-region-p) (< (mark) start))
               (set-marker (mark-marker) start))
             (save-restriction
               (narrow-to-region start (point-max))
               (apply #'funcall-interactively command args))))))

;; D
(hel-define-command hel-collection-eca-delete (count)
  "Run `hel-delete' with COUNT, never past the start of the ECA prompt."
  :multiple-cursors nil
  (declare (modes eca-chat-mode))
  (interactive "*p")
  (hel-collection-eca--call-in-prompt #'hel-delete count))

;; C-w in insert state
(hel-define-command hel-collection-eca-delete-backward-word ()
  "Run `hel-delete-backward-word', never past the start of the ECA prompt."
  :multiple-cursors nil
  (declare (modes eca-chat-mode))
  (interactive "*")
  (hel-collection-eca--call-in-prompt #'hel-delete-backward-word))

;;; .
(provide 'hel-collection-eca)
;;; hel-collection-eca.el ends here
