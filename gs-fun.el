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
(require 'popper)
(require 'consult)

(defvar gs-fun-buffer-actions '((Popper! . gs-fun-goto-popper-buffers)
                          (Consult! . consult-buffer)
                          (Kill! . gs-fun-kill-buffers))
  "Actions for the goto buffer selects.")

(defvar gs-fun-buffer-hist-size 100
  "The size limit for the buffer history.")

(defvar gs-fun-save-buffer-hist-file-name gs-fun-buffer-history
  
  "The filename to save the buffer history")

(defvar gs-fun-buffer-history '()
  "The actual list of recent buffers. Most recent first.")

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
;; Buffer interactive functions.
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;;Thinking about buffer functions. Perspective has some like bringing a
;;buffer from another perspective, or merging perspectives, and there is
;;the function below that goes to the active window for a buffer instead
;;of loading it if its active in another window. There is kill. But it
;;should be reasonable to make a grid that can be called from another
;;with at action function and it's own list. It could be completely
;;generic, maybe with a bool to say if it should have a warning face.


(defun gs-fun-goto-buffer ()
  "Use grid-select to goto a buffer in this perspective."
  (interactive)
  (gs-fun-save-buffer-history 
   (grid-select-actions+ (gs-fun-list-buffers) 'switch-to-buffer
                         nil
                         gs-fun-buffer-name-column-size
                         gs-fun-goto-buffer-grid-face
                         gs-fun-goto-buffer-current-face
                         gs-fun-goto-buffer-empty-face)))

(defun gs-fun-goto-buffer-no-popper-bufs ()
  "Use grid-select to goto a buffer in this perspective."
  (interactive)
  (gs-fun-save-buffer-history 
   (grid-select-actions+ (gs-fun-buffers-minus-popper-buffers)
                         'gs-fun-switch-to-buffer
                         gs-fun-buffer-actions
                         gs-fun-buffer-name-column-size
                         gs-fun-goto-buffer-grid-face
                         gs-fun-goto-buffer-current-face
                         gs-fun-goto-buffer-empty-face)))

(defun gs-fun-goto-popper-buffers ()
  "Go to a popper buffer if there are any.
Working with buffer names, not the buffers themselves. Provides a menu
in the mini-buffer if the buffer chosen is not alive."
  (interactive)
  (gs-fun-save-buffer-history 
   (grid-select-actions+ (gs-fun-popper-buffers)
                         'gs-fun-popper-open-latest
                         nil
                         gs-fun-buffer-name-column-size
                         gs-fun-goto-buffer-grid-face
                         gs-fun-goto-buffer-current-face
                         gs-fun-goto-buffer-empty-face)))

(defun gs-fun-kill-buffers ()
  "A recursive function to select and kill buffers.
It will stop when no choice is made."
  (interactive)
  (when (grid-select-actions+ (gs-fun-list-buffers) 'kill-buffer
                              nil
                              gs-fun-buffer-name-column-size
                              gs-fun-danger-grid-face
                              gs-fun-danger-current-face
                              gs-fun-danger-empty-face)
    (gs-fun-kill-buffers)))

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; Buffer helper functions.
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
(defun gs-fun-switch-to-buffer (buffer-name)
  "Switch to buffer with BUFFER-NAME.
If buffer has a window go to that window instead of bringing
the buffer here."
  (let ((window (get-buffer-window (get-buffer buffer-name)))))
  (if window 
      (select-window window)
    (switch-to-buffer buffer-name)))

(defun gs-fun-popper-open-latest (buffer)
  "Action function for loading a popper BUFFER when found."
  (when buffer
    (if (buffer-live-p (get-buffer buffer))
        (display-buffer buffer)
      (with-current-buffer buffer
        (run-hooks 'popper-open-popup-hook)))))

(defun gs-fun-list-buffers ()
  "List the buffers for the current perspective.
In reverse to get the non *--* buffers first."
  (gs-fun-most-recent-buffer-order
   (sort (persp-get-buffer-names) :reverse 1)))

(defun gs-fun-popper-buffers ()
  "Get a list of the Popper buffers in this popper group.
Actually it is only grouped by perspective if the popper-group-function
is popper-group-by-perspective."
  
  ;; find the buried ones, otherwise they don't become popper buffers
  ;; until you visit them.
  
  (let* ((group (when popper-group-function
                  (funcall popper-group-function)))
         (buffers (alist-get group popper-buried-popup-alist nil nil 'equal)))

    (if buffers
        (gs-fun-most-recent-buffer-order
         (mapcar #'(lambda (x) (buffer-name (cdr x)))
                 buffers))
      nil)))

(defun gs-fun-buffers-minus-popper-buffers ()
  "Give the perspective buffer list minus any Popper buffers."
  (gs-fun-most-recent-buffer-order
   (sort (seq-difference
          (persp-get-buffer-names)
          (gs-fun-popper-buffers))
         :reverse 1)))

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; Buffer History functions
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

(defun gs-fun-buffer-history-file ()
  "Return the full path to the buffer history file."
  (expand-file-name gs-fun-save-buffer-hist-file-name user-emacs-directory) )

(defun gs-fun-load-buffer-history ()
  "Load the gs-fun buffer history if it exists."
  (let ((file-name (gs-fun-buffer-history-file)))
    (when (f-file? file-name
                   (load file-name)))))

(defun gs-fun-persist-buffer-history ()
  "Persist the buffer history in the \='user-emacs-directory\='."
  (with-temp-file (gs-fun-buffer-history-file)
    (insert
     (format
      ";;; %s --- The gs-fun-buffer-history  -*- lexical-binding:t -*-\n"
      gs-fun-save-buffer-hist-file-name)
     
     ";;; Commentary: The save buffer history for recent-buffer ordering.\n"
     ";;; Code:\n"

     (format "(setq gs-fun-buffer-history '%s)\n"
             (take gs-fun-buffer-hist-size gs-fun-buffer-history))
     
     (format ";;; %s ends here." gs-fun-save-buffer-hist-file-name))))

(defun gs-fun-save-buffer-history (buffer-name)
  "Save the BUFFER-NAME to the history variable.
This will save any action names as well but those
will never appear in a buffer list, so will always
fall out when getting the list ordered by most recent."
  (message "save-buffer history %s" buffer-name)
  (when buffer-name 
    (setq gs-fun-buffer-history (append (list buffer-name) gs-fun-buffer-history))
    (message "history %s" gs-fun-buffer-history)
    (gs-fun-persist-buffer-history))
  buffer-name)

(defun gs-fun-some-intersection-pred (value test-list)
  "Find if VALUE is in TEST-LIST return it if so."
  (cl-some #'(lambda (y)
               (when (equal y value)
                 y))
           test-list))

(defun gs-fun-ordered-intersection (olist test-list)
  "Return a list that is the intersection of the two lists.
Returns the same order as the OLIST. Tests each entry of OLIST against
the contents of TEST-LIST."
  (delete nil
          (mapcar #'(lambda (x)
                      (gs-fun-some-intersection-pred x test-list))
                  olist)))

(defun gs-fun-most-recent-buffer-order (buffer-list)
  "Order the BUFFER-LIST, most recent first."
  (let* ((buffer-hist (seq-uniq gs-fun-buffer-history))
         ;; (first-buf (car buffer-hist))
         ;; (most-recent (append (cdr buffer-hist) (list first-buf)))
         (full-list (seq-uniq (append buffer-hist buffer-list)))
         (intersection (gs-fun-ordered-intersection full-list buffer-list))
         (recent-list (if (equal (buffer-name) (car intersection))
                          (append (cdr intersection)
                                  (list (car intersection)))
                        intersection)))

    ;;     (message "recent:\n Current buffer: %s\n Full: %s\n
    ;; bufferlist: %s\n int: %s\n final %s\n"
    ;;              (buffer-name)
    ;;              full-list buffer-list
    ;;              intersection
    ;;              recent-list)

    recent-list))


;; Load the history file if there is one.
(gs-fun-load-buffer-history)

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

(defun gs-fun-windows ()
  "A grid-select to split, balance and delete windows."
  (interactive)
  (let ((choice (grid-select
                 '(balance split-right split-below delete-others delete) nil
                 'grid-select-face1L
                 'grid-select-face3L
                 'grid-select-default-faceL)))
    
    (when choice
      (cond
       ((eq choice 'balance) (balance-windows))
       ((eq choice 'split-below) (split-window-below))
       ((eq choice 'split-right) (split-window-right))
       ((eq choice 'delete) (delete-window))
       ((eq choice 'delete-others) (delete-other-windows))))))

(defun gs-fun-window-actions ()
  "A grid-select to split, balance and delete windows.
Uses \='grid-select-actions\=' instead of grid-select."
  (interactive)
  (let ((action-list '((balance . balance-windows)
                       (split-right . split-window-right)
                       (split-below . split-window-below)
                       (delete-others . delete-other-windows)
                       (delete . delete-window))))
    
    (grid-select-actions action-list
                         nil
                         'grid-select-face1L
                         'grid-select-face3L
                         'grid-select-default-faceL)))

(provide 'gs-fun)
;;; gs-fun.el ends here.
