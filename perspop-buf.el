;;; perspop-buf.el --- Perspective and popper buffer menus  -*- lexical-binding:t -*-

;; Author: Erica Lina Qi (Zenie) <EricaLinaQi@posteo.com>
;; Copyright (C) 2025 Erica Lina Qi <EricaLinaQi@posteo.com>
;;
;; Package-Requires: ((emacs "29.1") (perspective "1.0") (popper "1.0"))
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
;; They all use select-grid-posframe.
;;
;; All of these functions use the buffer names and get the buffer from
;; the names as needed.
;;
;;  - perspop-buf-persp-switch
;;  - perspop-buf-goto-buffer
;;  - perspop-buf-goto-popper-buffers
;;  - perspop-buf-goto-to-buffer-no-popper-bufs
;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;; perspective and popper buffer selection functions.
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;;; Code:

(require 'perspective)
(require 'popper)
(require 'select-grid)

(defun perspop-buf-persp-switch ()
  "The same as persp-switch but with grid-select."
  (interactive)
  (let ((name (select-grid-posframe (persp-names)) ))
    (when name
      (persp-switch name))))

(defun perspop-buf-list-buffers ()
  "List the buffers for the current perspective.
In reverse to get the non *--* buffers first."
  (sort (persp-get-buffer-names) :reverse 1))

(defun perspop-buf-goto-buffer ()
  "Use select-grid to goto a buffer in this perspective."
  (interactive)
  (let ((buffer (select-grid-posframe (perspop-buf-list-buffers))))
    (if buffer
        (switch-to-buffer buffer))))

(defun perspop-buf-goto-buffer-no-popper-bufs ()
  "Use select-grid to goto a buffer in this perspective."
  (interactive)
  (let ((buffer (select-grid-posframe
                 (perspop-buf-buffers-minus-popper-buffers))))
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
                   (select-grid-posframe buffers))))
    (if buffer
        (if (buffer-live-p (get-buffer buffer))
            (display-buffer buffer)
          (with-current-buffer buffer
            (run-hooks 'popper-open-popup-hook)))
      (message "No Popper Buffers."))))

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

(provide 'perspop-buf)
;;; perspop-buf.el ends here.
