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

(require 'perspective)
(require 'popper)
(require 'grid-select)

(defvar gs-fun-buffer-actions '((Popper! . gs-fun-goto-popper-buffers)
                          (Kill! . gs-fun-kill-buffers))
  "Actions for the goto buffer selects.")

(defvar gs-fun-goto-buffer-grid-face 'gs-fun-grid-face
  "The face to use in the grid for goto to buffers.")
(defvar gs-fun-goto-buffer-current-face 'gs-fun-current-face
  "The face to use on the current cell for goto buffers.")
(defvar gs-fun-goto-buffer-empty-face 'gs-fun-empty-face
  "The face to use on the empty cells for goto buffers.")

(defvar gs-fun-danger-grid-face 'gs-fun-grid-warning-face
  "The face to use on the grid cells for danger actions.")
(defvar gs-fun-danger-current-face 'gs-fun-current-warning-face
  "The face to use on the current cell for danger actions.")
(defvar gs-fun-danger-empty-face 'gs-fun-empty-face
  "The face to use on the empty cells for danger.")


(defface gs-fun-current-face
  '((((background dark)) (:background "#224422"
                          :foreground "goldenrod"
                          :weight extra-bold
                          :height 1.4))
    (t                   (:background "MediumAquamarine")))
  "*Face used for cell at current position in Grid-select."
  :group 'gs-fun)

(defface gs-fun-grid-face
  '((default :foreground "blue3")
    (((class color) (min-colors 88) (background light))
     :background "#ddddff"
     :height 1.4)
    (((class color) (min-colors 88) (background dark))
     :background "#112211"
     :foreground "wheat"   ;;"#99BBAA"
     :height 1.4))
  "Face (Larger) used for cell values in Grid-select."
  :group 'gs-fun)

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

(defface gs-fun-current-face2
  '((((background dark)) (:background "#555532325555"
                          :foreground "MediumAquamarine"
                          :weight extra-bold
                          :height 1.4))
    (t                   (:background "MediumAquamarine")))
  "*Face used for cell at current position in Grid-select."
  :group 'gs-fun)

(defface gs-fun-grid-face2
  '((default :foreground "blue3")
    (((class color) (min-colors 88) (background light))
     :background "#ddddff"
     :height 1.4)
    (((class color) (min-colors 88) (background dark))
     :background "#331144"
     :foreground "wheat"   ;;"#99BBAA"
     :height 1.4))
  "Face (Larger) used for cell values in Grid-select."
  :group 'gs-fun)

(defface gs-fun-empty-face
  '((t :inherit default :height 1.4))
  "Face (Larger) for the empty cells in Grid-select."
  :group 'gs-fun)

(defface gs-fun-current-warning-face
  '((((background dark)) (:inherit error
                          :background "#555532323333"
                          :weight extra-bold
                          :height 1.4))
    (t                   (:background "MediumAquamarine")))
  "*Face used for cell at current position in Grid-select."
  :group 'gs-fun)

(defface gs-fun-grid-warning-face
  '( (((class color) (min-colors 88) (background light))
      :inherit warning
      :background "#ddddff"
      :height 1.4)
     (((class color) (min-colors 88) (background dark))
      :inherit warning
      :background "#440000"
      :height 1.4))
  "Face (Larger) used for cell values in Grid-select."
  :group 'gs-fun)


;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; Buffer interactive functions.
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

(defun gs-fun-goto-buffer ()
  "Use grid-select to goto a buffer in this perspective."
  (interactive)
  (grid-select-actions+ (gs-fun-list-buffers) 'switch-to-buffer
                        nil 22
                        gs-fun-goto-buffer-grid-face
                        gs-fun-goto-buffer-current-face
                        gs-fun-goto-buffer-empty-face))

(defun gs-fun-goto-buffer-no-popper-bufs ()
  "Use grid-select to goto a buffer in this perspective."
  (interactive)
  (grid-select-actions+ (gs-fun-buffers-minus-popper-buffers)
                        'switch-to-buffer
                        gs-fun-buffer-actions
                        26
                        gs-fun-goto-buffer-grid-face
                        gs-fun-goto-buffer-current-face
                        gs-fun-goto-buffer-empty-face))

(defun gs-fun-goto-popper-buffers ()
  "Go to a popper buffer if there are any.
Working with buffer names, not the buffers themselves. Provides a menu
in the mini-buffer if the buffer chosen is not alive."
  (interactive)
  (grid-select-actions+ (gs-fun-popper-buffers)
                        'gs-fun-popper-open-latest
                        nil
                        20
                        gs-fun-goto-buffer-grid-face
                        gs-fun-goto-buffer-current-face
                        gs-fun-goto-buffer-empty-face))

(defun gs-fun-kill-buffers ()
  "A recursive function to select and kill buffers.
It will stop when no choice is made."
  (interactive)
  (when (grid-select-actions+ (gs-fun-list-buffers) 'kill-buffer
                              nil
                              20
                              gs-fun-danger-grid-face
                              gs-fun-danger-current-face
                              gs-fun-danger-empty-face)
    (gs-fun-kill-buffers)))

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; Buffer helper functions.
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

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
  (sort (persp-get-buffer-names) :reverse 1))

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
        (mapcar #'(lambda (x) (buffer-name (cdr x)))
                buffers)
      nil)))

(defun gs-fun-buffers-minus-popper-buffers ()
  "Give the perspective buffer list minus any Popper buffers."
  (sort (seq-difference
         (persp-get-buffer-names)
         (gs-fun-popper-buffers))
        :reverse 1))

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
