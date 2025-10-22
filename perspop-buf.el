;;; perspop-buf.el --- Perspective and popper buffer menus  -*- lexical-binding:t -*-

;; Author: Erica Lina Qi (Zenie) <EricaLinaQi@posteo.com>
;; Copyright (C) 2025 Erica Lina Qi <EricaLinaQi@posteo.com>
;;
;; Package-Requires: ((emacs "29.1") (perspective "2.20") (popper "0.0"))
;; Keywords: convenience
;; URL: https://codeberg.org/ZeniesQis/perspop-buf.git.el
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
;; These are buffer and perspective select functions for perspective,
;; popper and the two combined. Popper should be used with a group function
;; of popper-group-by-perspective.
;;
;; There are functions to select Perspective buffers, Popper buffers and
;; Perspective buffers without Popper buffers.
;;
;; The windows select-grid might not belong here, but it is a small
;; select grid for balance, split-right, split-below, delete and
;; delete-others.  It was an easy experiment and it's actually nice.
;;
;; They all use grid-select.
;;
;; All of these functions use the buffer names and get the buffer from
;; the names as needed.
;;
;;  - perspop-buf-persp-switch
;;  - perspop-buf-persp-switch+  Adds Topics and Quick topic choices.
;;  - perspop-buf-goto-buffer
;;  - perspop-buf-goto-popper-buffers
;;  - perspop-buf-goto-to-buffer-no-popper-bufs
;;  - perspop-buf-windows
;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;; perspective and popper buffer selection functions.
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;;; Code:

(require 'perspective)
(require 'popper)
(require 'grid-select)

(defface perspop-buf-face4L
  '((((background dark)) (:background "#224422"
                          :foreground "goldenrod"
                          :weight extra-bold
                          :height 1.4))
    (t                   (:background "MediumAquamarine")))
  "*Face used for cell at current position in Grid-select."
  :group 'perspop-buf)

(defface perspop-buf-face3L
  '((default :foreground "blue3")
    (((class color) (min-colors 88) (background light))
     :background "#ddddff"
     :height 1.4)
    (((class color) (min-colors 88) (background dark))
     :background "#112211"
     :foreground "wheat"   ;;"#99BBAA"
     :height 1.4))
  "Face (Larger) used for cell values in Grid-select."
  :group 'perspop-buf)

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

(defface perspop-buf-face2L
  '((((background dark)) (:background "#555532325555"
                          :foreground "MediumAquamarine"
                          :weight extra-bold
                          :height 1.4))
    (t                   (:background "MediumAquamarine")))
  "*Face used for cell at current position in Grid-select."
  :group 'perspop-buf)

(defface perspop-buf-face1L
  '((default :foreground "blue3")
    (((class color) (min-colors 88) (background light))
     :background "#ddddff"
     :height 1.4)
    (((class color) (min-colors 88) (background dark))
     :background "#331144"
     :foreground "wheat"   ;;"#99BBAA"
     :height 1.4))
  "Face (Larger) used for cell values in Grid-select."
  :group 'perspop-buf)

(defface perspop-buf-empty-faceL
  '((t :inherit default :height 1.4))
  "Face (Larger) for the empty cells in Grid-select."
  :group 'perspop-buf)

(defun perspop-buf-persp-switch ()
  "The same as persp-switch but with grid-select."
  (interactive)
  (let ((name (grid-select (persp-names) 18
                           'perspop-buf-face1L 'perspop-buf-face2L 'perspop-buf-empty-faceL) ))
    (when name
      (persp-switch name))))

(defun perspop-buf-persp-switch+ ()
  "The same as persp-switch but with Topics and Quick choices
to select a topic and go, or create a new quick topic."
  (interactive)
  (let* ((names (append (persp-names) '(Topics! Quick!)))
         (name (grid-select names 18
                            'perspop-buf-face1L 'perspop-buf-face2L 'perspop-buf-empty-faceL)) )
    (when name
      (cond
       ((eq name 'Topics!) (persp-topics-select-and-go))
       ((eq name 'Quick!) (persp-topics-quick-topic))
       (t (persp-switch name))))))

(defun perspop-buf-list-buffers ()
  "List the buffers for the current perspective.
In reverse to get the non *--* buffers first."
  (sort (persp-get-buffer-names) :reverse 1))

(defun perspop-buf-goto-buffer ()
  "Use select-grid to goto a buffer in this perspective."
  (interactive)
  (let ((buffer (grid-select (perspop-buf-list-buffers) 22
                             'perspop-buf-face3L 'perspop-buf-face4L 'perspop-buf-empty-faceL)))
    (if buffer
        (switch-to-buffer buffer))))

(defun perspop-buf-goto-buffer-no-popper-bufs ()
  "Use select-grid to goto a buffer in this perspective."
  (interactive)
  (let ((buffer (grid-select
                 (perspop-buf-buffers-minus-popper-buffers) 26
                 'perspop-buf-face3L 'perspop-buf-face4L 'perspop-buf-empty-faceL)))
    (if buffer
        (switch-to-buffer buffer))))

(defun perspop-buf-goto-popper-buffers ()
  "Go to a popper buffer if there are any.
Working with buffer names, not the buffers themselves.
Provides a menu in the mini-buffer if the buffer chosen
is not alive."
  
  (interactive)
  (let* ((buffers (perspop-buf-popper-buffers))
         (buffer (when buffers
                   (grid-select buffers 20
                                'perspop-buf-face3L 'perspop-buf-face4L 'perspop-buf-empty-faceL))))
    (when buffer
      (if (buffer-live-p (get-buffer buffer))
          (display-buffer buffer)
        (with-current-buffer buffer
          (run-hooks 'popper-open-popup-hook))))))

(defun perspop-buf-popper-buffers ()
  "Get a list of the Popper buffers in this popper group.
Actually it is only grouped by perspective if the popper-group-function
is popper-group-by-perspective."
  
  (let* ((group (when popper-group-function
                  (funcall popper-group-function)))
         (buffers (alist-get group popper-buried-popup-alist nil nil 'equal)))

    (if buffers
        (mapcar #'(lambda (x) (buffer-name (cdr x)))
                buffers)
      nil)))

(defun perspop-buf-buffers-minus-popper-buffers ()
  "Give the perspective buffer list minus any Popper buffers."
  (sort (seq-difference
         (persp-get-buffer-names)
         (perspop-buf-popper-buffers))
        :reverse 1))

(defun perspop-buf-windows ()
  "A select grid to split, balance and delete windows."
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

(provide 'perspop-buf)
;;; perspop-buf.el ends here.
