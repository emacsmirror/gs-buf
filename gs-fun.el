;;; gs-fun.el --- Grid-Select fun functions  -*- lexical-binding:t -*-

;; Author: Erica Lina Qi (Zenie) <EricaLinaQi@posteo.com>
;; Copyright (C) 2025 Erica Lina Qi <EricaLinaQi@posteo.com>
;;
;; Package-Requires: ((emacs "29.1") (perspective "2.20") (popper "0.0"))
;; Keywords: convenience
;; URL: https://codeberg.org/ZeniesQis/gs-fun.git.el
;; Version: 0.1
;; Separator: -

;; This program is free software; you can redistribute it and/or modify
;; it under the terms of the GNU General Public License as published by
;; the Free Software Foundation, either version 3 of the License, or
;; (at your option) any later version.

;; This program is distributed in the hope that it will be useful,
;; but WITHOUT ANY WARRANTY; without even the implied warranty of
;; MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
;; GNU General Public License for more details.

;; You should have received a copy of the GNU General Public License
;; along with this program.  If not, see <https://www.gnu.org/licenses/>.


;;; Commentary:
;; Grid-Select functions for fun or Grid-select fun functions. Useful
;; simple functions that leverage grid select to make nice interfaces.
;;
;; These are buffer and perspective select functions for perspective,
;; popper and the two combined. Popper should be used with a group function
;; of popper-group-by-perspective.
;;
;; There are functions to select Perspective buffers, Popper buffers and
;; Perspective buffers without Popper buffers.
;;
;; The windows grid-select is fun, and gave the impetus to change the
;; the name of this to gs-fun., gs-fun-windows is a small
;; select grid for balance, split-right, split-below, delete and
;; delete-others.  It was an easy experiment and it's actually nice.
;; This function has grown further as a tester of grid-select.
;; Grid select  now has `continue' which is an internal recursion for
;; grid-selects that do repeatable actions like `gs-fun-windows'.
;; It also now has `auto-select' and 4 new choices which are:
;; Up!, Right!, Down! Left!.  Typing ! completely changes the
;; the grid to one for moving.
;;
;; Everything here uses grid-select.  There are also a few nice
;; faces that work well with Grid-Select
;;
;; All of these functions use the buffer names and get the buffer from
;; the names as needed.
;;
;;  - gs-fun-goto-buffer
;;  - gs-fun-goto-popper-buffers
;;  - gs-fun-goto-to-buffer-no-popper-bufs
;;  - gs-fun-windows
;;  - gs-fun-window-actions - the same as the gs-fun-windows function but
;;     uses grid-select-actions instead of a cond.
;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;; perspective and popper buffer selection functions.
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;;; Code:

(require 'grid-select)
(require 'perspective)
(require 'projectile)
(require 'project)
(require 'popper)
(require 'consult)
(require 'f)

(defvar gs-fun-buffer-source :perspective
  "Source to retrieve buffers from.
Choices are :all :perspective :projectile, :project and nil.
The default behavior with nil will be :all.")

(defvar gs-fun-no-popper nil
  "Eliminate Popper buffers from your main buffer list.
Set to t if you use Popper and don't want popper buffers in your buffer
list.")

(defvar gs-fun-buffer-auto-select nil
  "Choose to use auto-select or not, in buffer selection.
Does not apply to the Kill the selector.")

(defvar gs-fun-buffer-actions '((Popper! . gs-fun-goto-popper-buffer)
                          (Find! . gs-fun-find-file)
                          (Consult! . consult-buffer)
                          (Kill! . gs-fun-kill-buffers))
  "Actions for the goto buffer selects.")

(defvar gs-fun-popper-actions '((Bury-all! . popper--bury-all)
                          (Open-all! . popper--open-all))
  "The action list to append to the `gs-fun--goto-popper-buffers' `grid-select'.
The Key values here will be shown along with the active popper-buffers
and will call the functions given if chosen.")

(defvar gs-fun-buffer-name-column-size 24
  "The column size for displaying buffer names.")

(defvar gs-fun-goto-buffer-grid-face 'grid-select-grid-face1
  "The face to use in the grid for goto to buffers.")
(defvar gs-fun-goto-buffer-current-face 'grid-select-current-face1
  "The face to use on the current cell for goto buffers.")
(defvar gs-fun-goto-buffer-empty-face 'grid-select-empty-face1
  "The face to use on the empty cells for goto buffers.")

(defvar gs-fun-danger-grid-face 'grid-select-grid-warning-face
  "The face to use on the grid cells for danger actions.")
(defvar gs-fun-danger-current-face 'grid-select-current-warning-face
  "The face to use on the current cell for danger actions.")
(defvar gs-fun-danger-empty-face 'grid-select-empty-warning-face
  "The face to use on the empty cells for danger.")


;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; Miscellaneous interactive functions.
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

(defun gs-fun-windows ()
  "A `grid-select' to split, balance and delete windows.
Uses \='grid-select-actions\=' instead of `grid-select'.
Actions are named for single letter selection. Auto-select
is turned on."
  (interactive)
  (let ((action-list '((Balance . balance-windows)
                       (split-Right . split-window-right)
                       (split-beLow . split-window-below)
                       (delete-Others . delete-other-windows)
                       (Delete . delete-window)
                       (Up! . windmove-up)
                       (Right! . windmove-right)
                       (Down! . windmove-down)
                       (Left! . windmove-left))))
    
    (grid-select :action-list action-list
                 :grid-face 'grid-select-grid-faceL
                 :current-face 'grid-select-current-faceL
                 :auto-select 1
                 :continue 1
                 :empty-face'grid-select-empty-faceL)))

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; Buffer interactive functions.
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;;Thinking about buffer functions. Perspective has some like bringing a
;;buffer from another perspective, or merging perspectives, and there is
;;the function below that goes to the active window for a buffer instead
;; of bringing it into the active window.

;; Lots of things should be done with display-buffer-alist.


(cl-defun gs-fun-goto-buffer (&key source files file-or-process no-popper)
  "Use `grid-select' to goto a buffer.
Give a list of buffer names from SOURCE.
SOURCE will default to `gs-fun-buffer-source'. Filter the list accordingly.
FILES indicates file buffers only, FILE-OR-PROCESS true will return
only buffers with files or processes. NO-POPPER will remove any
popper buffers from the list."
  (interactive)
  (message "Switch to buffer.")
  (grid-select :items (gs-fun-buffer-names
                       :source source
                       :files files
                       :file-or-process file-or-process
                       :no-popper no-popper)
               :action 'switch-to-buffer
               :action-list gs-fun-buffer-actions
               :history-key :buffer
               :current-item (buffer-name)
               :column-width gs-fun-buffer-name-column-size
               :grid-face gs-fun-goto-buffer-grid-face
               :current-face gs-fun-goto-buffer-current-face
               :empty-face gs-fun-goto-buffer-empty-face
               :auto-select gs-fun-buffer-auto-select))

(defun gs-fun-goto-popper-buffer (&optional source)
  "Go to a popper buffer in list from SOURCE if there are any.
Working with buffer names, not the buffers themselves. Provides a menu
in the mini-buffer if the buffer chosen is not alive."
  (interactive)
  (message "Pop to Popper buffer.")
  (grid-select :items (gs-fun-popper-buffers source)
               :action 'gs-fun-popper-open-latest
               :action-list gs-fun-popper-actions
               :history-key :buffer
               :current-item (buffer-name)
               :column-width gs-fun-buffer-name-column-size
               :grid-face gs-fun-goto-buffer-grid-face
               :current-face gs-fun-goto-buffer-current-face
               :empty-face gs-fun-goto-buffer-empty-face
               :auto-select gs-fun-buffer-auto-select))

(cl-defun gs-fun-kill-buffers (&key source files file-or-process no-popper)
  "A recursive function to select and kill buffers.
It will stop when no choice is made.
Give a list of buffer names from SOURCE.
SOURCE will default to `gs-fun-buffer-source'. Filter the list accordingly.
FILES indicates file buffers only, FILE-OR-PROCESS true will return
only buffers with files or processes. NO-POPPER will remove any
popper buffers from the list.

Note: This might seem to be a good candidate for using `grid-select's continue
parameter. But that parameter recurses and maintains the original list. It doesn't
know the list has changed outside of it's little world. So we recurse here."
  (interactive)
  
  (message "Kill Buffers")
  (when (grid-select :items (gs-fun-buffer-names
                             :source source
                             :files files
                             :file-or-process file-or-process
                             :no-popper no-popper)
                     :action 'kill-buffer
                     :column-width gs-fun-buffer-name-column-size
                     :grid-face gs-fun-danger-grid-face
                     :current-face gs-fun-danger-current-face
                     :empty-face gs-fun-danger-empty-face)
    (gs-fun-kill-buffers)))

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; Getting buffer lists.
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

(cl-defun gs-fun-buffer-names (&key source files file-or-process no-popper)
  "Give a list of buffer names from SOURCE.
SOURCE will default to `gs-fun-buffer-source'. Filter the list accordingly.
FILES indicates file buffers only, FILE-OR-PROCESS true will return
only buffers with a FILE-OR-PROCESS. NO-POPPER will remove any
popper buffers from the list."
  (let* ((no-popper (or no-popper gs-fun-no-popper))
         (buffer-names
          (delete nil
                  (mapcar #'buffer-name
                          (gs-fun-buffers :source source
                                    :files files
                                    :file-or-process file-or-process)))))
    (if no-popper
        (gs-fun-minus-popper buffer-names source)
      buffer-names)))

(cl-defun gs-fun-buffers (&key source files file-or-process)
  "Give a list of buffers from SOURCE.
SOURCE will default to `gs-fun-buffer-source'. Filter the list accordingly.
FILES indicates file buffers only, FILE-OR-PROCESS true will return
only buffers with files or processes."
  (let* ((buffers (gs-fun-buffers-from-source source)))
    (cond (file-or-process
           (gs-fun-buffers-with-file-or-process buffers))
          (files (gs-fun-file-buffers  buffers))
          (t buffers))))

(defun gs-fun-buffers-from-source (&optional source)
  "Retrieve buffer list from SOURCE.
Sources are :all :perspective :projectile and :project."
  (let ((source (or source gs-fun-buffer-source)))
    (cond
     ((equal :all source) (buffer-list))
     ((equal :perspective source) (persp-get-buffers))
     ((equal :projectile source) (projectile-project-buffers))
     ((equal :project source) (project-buffers (project-current)))
     (t (buffer-list)))) )

(defun gs-fun-popper-buffers (&optional source)
  "Get a list of the Popper buffers in this popper group from SOURCE.
Actually it is only grouped by perspective if the `popper-group-function'
is `popper-group-by-perspective'."
  
  ;; find the buried ones, otherwise they don't become popper buffers
  ;; until you visit them.
  
  (let* ((source (or source gs-fun-buffer-source))
         (group-function (cond
                          ((equal :perspective source) #'popper-group-by-perspective)
                          ((equal :projectile source) #'popper-group-by-projectile)
                          ((equal :project source) #'popper-group-by-project)
                          (t nil)))
         (group (when group-function
                  (funcall group-function))))
    (mapcar #'cdr
            (alist-get group popper-buried-popup-alist nil nil 'equal))))

(defun gs-fun-minus-popper (name-list &optional source)
  "Give the NAME-LIST of buffers minus any Popper buffers from SOURCE."
  (sort (seq-difference
         name-list
         (gs-fun-get-buffer-names (gs-fun-popper-buffers source)))
        :reverse 1))

(defun gs-fun-file-buffers (buffers)
  "Returns a list of BUFFERS visiting files."
  (cl-remove-if-not (lambda (b) (buffer-file-name b))
                    buffers))

(defun gs-fun-buffers-with-file-or-process (buffers)
  "Return only those BUFFERS backed by files or processes."
  (cl-remove-if-not (lambda (b) (or (buffer-file-name b)
                               (get-buffer-process b)))
                    buffers))

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; Buffer helper functions.
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
(defun gs-fun-find-file ()
  "Find a file with a prompt.
Can be called programmatically, to get the
same behavior as \='find-file\=' interactive."
  (find-file-read-args "Find file: "
                       (confirm-nonexistent-file-or-buffer)))

(defun gs-fun-switch-to-buffer (buffer-name)
  "Switch to buffer with BUFFER-NAME.
If buffer has a window go to that window instead of bringing
the buffer here."
  (let ((window (get-buffer-window (get-buffer buffer-name))))
    (if window
        (select-window window)
      (switch-to-buffer buffer-name))))

(defun gs-fun-popper-open-latest (buffer)
  "Action function for loading a popper BUFFER when found."
  (when buffer
    (if (buffer-live-p (get-buffer buffer))
        (display-buffer buffer)
      (with-current-buffer buffer
        (run-hooks 'popper-open-popup-hook)))))

(defun gs-fun-get-buffer-names (buffers)
  "Return a list of the BUFFERS names."
  (mapcar #'buffer-name buffers))

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;Consult sources, maybe preview someday.
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; Working on using consult sources to present lists.
;; The collection at this point has the entire collection
;; That consult provides from it's sources.
;; There are then additional mechanisms
;; to narrow that selection to display the desired selection list.
;; Its all entwined with preview, completing read and the mini-buffer,
;; Because that's what Consult is.

;; I think I need to somehow feed the minibuffer-with-setup-hook
;; with a variation of this... Still more to figure out.

;; Basically I need to use completing read or emulate completing read.
;; Or just build it up from scratch. I don't need completing read,
;; and preview functionality could be easier without it.
;; but consult's candidate filtering is entwined with completing read.

;; (:append (lambda ()
;;            (add-hook 'after-change-functions #'consult--tofu-hide-in-minibuffer nil 'local)
;;            (consult--setup-keymap keymap (consult--async-p table) narrow preview-key)
;;            (when initial-narrow (consult-narrow initial-narrow))
;;            (setq-local minibuffer-default-add-function
;;                        (apply-partially #'consult--add-history (consult--async-p table) add-history)
;;                        kill-transform-function #'consult--tofu-strip)))

;; I think grid-select should have a current-value changed hook,
;; and I could do something there. Whether I put the value in the
;; mini-buffer or trigger a function to do a preview directly,
;; I don't know.  Consult preview just hooks into the minibuffer
;; and grabs changes and values from there.

;; what is here is a combination of
;; consult-buffer -> consult--multi -> consult--read-1 -> consult--with-preview-f
;; still a bit further to unwind before it might work.
;;
;; It would be better if I could just wrap some code --with-preview and
;; feed values to the minibuffer. But I don't understand it all just yet.
;;
;; (defun gs-fun-consult-buffers (&optional sources)
;;   (let* ((sources (or sources consult-buffer-sources))
;;          (sources (consult--multi-enabled-sources sources))
;;          (collection (consult--multi-collection sources))
;;          (history 'consult--buffer-history)

;; (category    'multi-category)
;; (predicate   (apply-partially #'consult--multi-predicate sources))
;; (annotate    (apply-partially #'consult--multi-annotate sources))
;; (group       (apply-partially #'consult--multi-group sources))
;; (lookup      (apply-partially #'consult--multi-lookup sources))
;; (preview-key (consult--multi-preview-key sources))
;; (narrow      (consult--multi-narrow sources))
;; (transform (lambda (narrow input cand)
;;              (funcall lookup cand
;;                       (funcall table nil) input narrow)))
;; (candidate  (apply-partially #'run-hook-with-args-until-success
;;                              'consult--completion-candidate-hook))


;; (select (grid-select collection)))

;; (When-let (history (plist-get (cdr selected) :history))
;;           (add-to-history history selected)))

;; )


;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; Other interactive functions.
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;


(provide 'gs-fun)
;;; gs-fun.el ends here.
