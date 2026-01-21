;;; gs-buf.el --- Grid-Select buffer functions  -*- lexical-binding:t -*-

;; Author: Erica Lina Qi (Zenie) <EricaLinaQi@posteo.com>
;; Copyright (C) 2025 Erica Lina Qi <EricaLinaQi@posteo.com>
;;
;; Package-Requires: ((emacs "29.1") (perspective "2.20") (popper "0.4.8") (f "0.21.0"))
;; Keywords: convenience
;; URL: https://codeberg.org/ZeniesQis/gs-buf.git.el
;; Version: 0.1
;; SPDX-License-Identifier: GPL-2.0-or-later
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
;; These are buffer list, selection and cycling functions.
;; The buffer list can come from different sources and there is
;; accomodations for popper buffer lists as well.
;;
;; Sources are :all or nil, :perspective, :projectile, or :project.
;;
;; There is a list of configurations which can be
;; modified or added to as you wish.
;;
;; Select buffer will ask for a configuration
;; from a selection when called interactively.
;;
;;  - gs-buf-select
;;  - gs-buf-auto-select
;;  - gs-buf--select
;;  - gs-buf-kill
;;  - gs-buf-buffers
;;  - gs-buf-buffers-with-config
;;  - gs-buf-buffer-names
;;  - gs-buf-buffer-names-with-config

;;  - gs-buf-auto-next-ring
;;  - gs-buf-auto-previous-ring
;;  - gs-buf-next-ring
;;  - gs-buf-previous-ring

;;; Code:

(require 'grid-select)
(require 'ring)
(require 'project)
(require 'f)

(defvar gs-buf-buffer-source nil
  "Source to retrieve buffers from.
Choices are :all :perspective :projectile, :project and nil.
The default behavior with nil will be :all.")

(defvar gs-buf-no-popper nil
  "Eliminate Popper buffers from your main buffer list.
Set to t if you use Popper and don't want popper buffers in your buffer
list.")

(defvar gs-buf-ring-switch-fn #'gs-buf-switch-to-buffer
  "The function to use when switching buffers with rings.
Does not apply to popper rings.")

(defvar gs-buf-auto-select nil
  "Choose to use auto-select or not, in buffer selection.
Does not apply to the Kill the selector.")

(defvar gs-buf-default-buffer-action 'gs-buf-switch-to-buffer
  "The default action for the `gs-buf-select' function.")

(defvar gs-buf-buffer-actions '((Find! . gs-buf-find-file)
                          (Kill! . gs-buf-kill))
  "Actions for the goto buffer selects.")

(defvar gs-buf-popper-actions nil
  "The action list to append to the Popper buffers `grid-select'.
The Key values here will be shown along with the active popper-buffers
and will call the functions given if chosen.")

(defvar gs-buf-name-column-size 24
  "The column size for displaying buffer names.")

(defvar gs-buf-goto-buffer-grid-face 'grid-select-grid-face1
  "The face to use in the grid for goto to buffers.")
(defvar gs-buf-goto-buffer-current-face 'grid-select-current-face1
  "The face to use on the current cell for goto buffers.")
(defvar gs-buf-goto-buffer-empty-face 'grid-select-empty-face1
  "The face to use on the empty cells for goto buffers.")

(defvar gs-buf-danger-grid-face 'grid-select-grid-warning-face
  "The face to use on the grid cells for danger actions.")
(defvar gs-buf-danger-current-face 'grid-select-current-warning-face
  "The face to use on the current cell for danger actions.")
(defvar gs-buf-danger-empty-face 'grid-select-empty-warning-face
  "The face to use on the empty cells for danger.")

;;-----------------------------------------------------------------
;; Filtering buffer lists.

(defvar gs-buf-shell-modes '(eshell-mode shell-mode term-mode vterm-mode))
(defvar gs-buf-special-modes '(message-mode special-mode backtrace-mode))

(defvar gs-buf-repl-modes '(inferior-emacs-lisp-mode
                      inferior-python-mode
                      cider-repl-mode
                      slime-mode
                      fennel-repl-mode
                      matlab-shell-mode
                      eshell-mode
                      shell-mode
                      term-mode
                      vterm-mode
                      geiser-repl-mode
                      eat-mode
                      jupyter-repl-mode
                      inferior-ess-julia-mode))

(defvar gs-buf-configurations
  '(((:name . repls)
     (:action . gs-buf-popper-toggle)
     (:ring-fn . gs-buf-popper-next-prev)
     (:no-popper . 0)
     (:buffer-type . :repl))
    
    ((:name . shells)
     (:action . gs-buf-popper-toggle)
     (:ring-fn . gs-buf-popper-next-prev)
     (:no-popper . 0)
     (:buffer-type . :shell))
    
    ((:name . shells-or-repls)
     (:action . gs-buf-popper-toggle)
     (:ring-fn . gs-buf-popper-next-prev)
     (:no-popper . 0)
     (:buffer-type . :shell-or-repl))
    
    ((:name . special)
     (:action . gs-buf-switch-to-buffer)
     (:ring-fn . gs-buf-popper-next-prev)
     (:buffer-type . :special)
     (:no-popper . 0)
     (:not-current . t))

    ((:name . popper)
     (:action . gs-buf-popper-toggle)
     (:action-list . gs-buf-popper-actions)
     (:buffer-type . :popper)
     (:ring-fn . gs-buf-popper-next-prev))
    
    ;; non-popper
    
    ((:name . files)
     (:action . gs-buf-switch-to-buffer)
     (:buffer-type . :file)
     (:no-popper . t)
     (:not-current . t))
    
    ((:name . dired)
     (:action . gs-buf-switch-to-buffer)
     (:buffer-type . :dired)
     (:no-popper . t)
     (:not-current . t))

    ((:name . files-or-dired)
     (:action . gs-buf-switch-to-buffer)
     (:buffer-type . :file-or-dired)
     (:no-popper . t)
     (:not-current . t))
    
    ((:name . files-or-processes)
     (:action . gs-buf-switch-to-buffer)
     (:buffer-type . :file-or-process)
     (:no-popper . t)
     (:not-current . t))

    ((:name . org-files)
     (:action . gs-buf-switch-to-buffer)
     (:buffer-type . :file)
     (:in-modes . (org-mode))
     (:no-popper . t)
     (:not-current . t))
    
    ((:name . all)
     (:action . gs-buf-switch-to-buffer)
     (:action-list . gs-buf-buffer-actions)
     (:no-popper . t)))

  "Buffer selection configurations for easy list and `grid-select' creation.

:name   - the name of the configuration.

Possible configuration fields:

For grid-select:
:action .      Action function for `grid-select'
:action-list . List of Action items for `grid-select'. Can be the
symbol name of the variable holding a list or an
actual list..

For retrieval of the buffer list:
:source .        Buffer-list source if not the default.
:buffer-type .   :file, :dired, :shell, :repl, :file-or-process,
                   :file-or-dired, :shell-or-repl, :popper, and :special.

:not-visible .   If true only non-visible buffers.
:only-visible .  If true only-visible buffers.
:no-popper .     If true, remove popper buffers from the list.
:not-current .   If true omit the current buffer.
:in-names  .     A list of names/regexes to match. Can be a symbol.
:not-in-names .  A list of names to not match.  Can be a symbol.
:in-modes  .     A list of modes to match. Can be a symbol.
:not-in-modes .  A list of modes to not match. Can be a symbol.")

;; buffer type to configuration map.

(defvar gs-buf-auto-types
  '((:file . files)
    (:process . files-or-processes)
    (:dired . files-or-dired)
    (:repl . shells)
    (:shell . repls)
    (:special . special)
    (:popper . popper)
    (:org-file . org-files))
  
  "A list to associate buffer-type to a buffer-configuration.
the buffer-type keyword for a key
and a buffer configuration name for the value.

This used for both auto-select and auto-next and previous.
The current buffer is identified and the corresponding configuration
name is used to populate the buffer select grid or choose a buffer-ring.")

(defvar gs-buf-buffer-types
  '((:org-file . org-files))
  
  "Define new types to identify the type of buffer you are visiting.
The key is a unique keyword to use in `gs-buf-auto-types'
The value is a name in the `gs-buf-configurations' list.

The key will be used to look up the proper configuration to automatically
use in the `gs-buf-auto-types'. The configuration name
is used to test if a buffer is of that type.

The configurations listed here will be used when identifying the type
of buffer you are visiting. They will be searched in order before looking
for the basic buffer-types which are the most common match.")

(defvar gs-buf-rings nil
  "An alist of actual buffer rings by name.

They are created directly from the `gs-buf-configurations'
and share the same names.

These should be re-populated as needed by different hooks depending upon
your configuration. If you do not use perspectives, project or
projectile the only necessary hook is: `buffer-list-update-hook.' For
Perspectives add `persp-switch-hook', and if you use Persp-topics add
`persp-topics-post-create-hook.' For Projectile use the
`projectile-after-switch-project.' If you use Project I don't know what to
use.")

(defvar gs-buf-consult-action '()
  "A consult action item if consult is present.")

(defvar gs-buf-persp-source nil
  "Buffer source for perspective if present.")

(defvar gs-buf-projectile-source nil
  "Buffer source for projectile if present.")

(defvar gs-buf-popper-source nil
  "Non-nil if popper is present.")

(defvar gs-buf-popper-action '()
  "The action list entry for popper if present.")

(defun gs-buf-insure-action (action-list action)
  "This makes sure there is an ACTION entry in ACTION-LIST.
It appends the action item to the action-list if it does not exist."
  (let ((action-name (car action)))
    (if (eq 0 (length
               (seq-filter
                (lambda (i) (equal i action-name))
                (map-keys action-list))))
        (append (list action) action-list)
      action-list)))

;; Buffer switching integration: Perspective
(when (package-installed-p 'perspective)
  (declare-function persp-get-buffers "perspective.el")
  (declare-function persp-mode "perspective.el")

  (setf gs-buf-persp-source 'persp-get-buffers))


;; Buffer switching integration: Projectile
(when (package-installed-p 'projectile)
  (declare-function projectile-project-buffers "projectile.el")
  (declare-function projectile-mode "projectile.el")

  (setf gs-buf-projectile-source 'projectile-project-buffers))

(when (package-installed-p 'consult)
  (declare-function consult-buffer "consult.el")
  (setf gs-buf-consult-action '(Consult! . consult-buffer))
  (setf gs-buf-buffer-actions
        (gs-buf-insure-action gs-buf-buffer-actions gs-buf-consult-action)))

(when (package-installed-p 'popper)
  ;; ;; for the source.
  (require 'popper)  ;; for the variables.
  (declare-function popper-group-by-perspective "popper.el")
  (declare-function popper-group-by-projectile "popper.el")
  (declare-function popper-group-by-project "popper.el")
  
  ;; (setq gs-buf-popper-buried popper-buried-popup-alist)
  ;; (setq gs-buf-popper-open popper-open-popup-alist )

  ;; For the templates and the rings.
  (declare-function popper-toggle "popper.el")
  (declare-function popper--bury-all "popper.el")
  (declare-function popper--open-all "popper.el")
  (declare-function popper--delete-popup "popper.el")
  (declare-function popper-open-hook "popper.el")

  ;; Create the action lists for the grid selects.
  (setf gs-buf-popper-source t)
  (setf gs-buf-popper-actions '((Bury-all! . popper--bury-all)
                          (Open-all! . popper--open-all)))
  (setf gs-buf-popper-action '(Popper! . (lambda () (gs-buf-select 'popper))))
  (setf gs-buf-buffer-actions
        (gs-buf-insure-action gs-buf-buffer-actions gs-buf-popper-action)))
;;----------------------------------------------------------------
;; interactive functions.
;;----------------------------------------------------------------

(defun gs-buf-auto-select ()
  "Automatically choose a buffer list for the current buffer.
Looks at the current buffer, determines the type, then
looks to the gs-buf-buffer-to-configuration map to retrieve the
associated buffer configuration and display a select grid with
that configuration."
  (interactive)
  (gs-buf-select
   (gs-buf-get-config-for-buffer)))

(defun gs-buf-select (name)
  "Create a `grid-select' using the buffer configuration with NAME."
  (interactive
   (list
    (gs-buf-buffer-grid-select :items (gs-buf-get-select-config-names))))
  (let-alist (gs-buf-get-select-config name)
    (gs-buf-buffer-grid-select
     :items (gs-buf-buffer-names
             :source .:source
             :buffer-type .:buffer-type
             :not-visible .:not-visible
             :only-visible .:only-visible
             :no-popper .:no-popper
             :not-current .:not-current
             :in-names (gs-buf-get-list-or-value .:in-names)
             :not-in-names (gs-buf-get-list-or-value .:not-in-names)
             :in-modes (gs-buf-get-list-or-value .:in-modes)
             :not-in-modes (gs-buf-get-list-or-value .:not-in-modes))
     :action .:action
     ;; get the value of action-list as needed.
     :action-list (gs-buf-get-list-or-value .:action-list))))

;; for convenience.
(defun gs-buf-goto-buffer ()
  "Grid select with all buffers from source without popper buffers."
  (interactive)
  (gs-buf-select 'all))

(cl-defun gs-buf-kill (&key source
                      buffer-type
                      not-visible only-visible no-popper)
  "A recursive function to select and kill buffers.
It will stop when no choice is made.
Give a list of buffer names from SOURCE.
SOURCE will default to `gs-buf-buffer-source'. Filter the list according
to BUFFER-TYPE, NOT-VISIBLE, ONLY-VISIBLE and NO-POPPER will remove any
popper buffers from the list.

Note: This might seem to be a good candidate for using `grid-select's
continue parameter. But that parameter recurses and maintains the
original list. It doesn't know the list has changed outside of it's
little world. So we recurse here."
  (interactive)
  
  (message "Kill Buffers")
  (when (grid-select :items (gs-buf-buffer-names
                             :source source
                             :buffer-type buffer-type
                             :not-visible not-visible
                             :only-visible only-visible
                             :no-popper no-popper)
                     :action 'kill-buffer
                     :column-width gs-buf-name-column-size
                     :grid-face gs-buf-danger-grid-face
                     :current-face gs-buf-danger-current-face
                     :empty-face gs-buf-danger-empty-face)
    (gs-buf-kill)))

;;-------------------------------------------------------------------
;; Using Rings
;;-------------------------------------------------------------------

(defun gs-buf-ring-next-auto ()
  "Move to the next buffer in the ring.
Automatically choose the ring based on the `current-buffer'."
  (interactive)
  (gs-buf-ring-next
   (gs-buf-get-ring-for-buffer)))

(defun gs-buf-ring-previous-auto ()
  "Move to the previous buffer in the ring.
Automatically choose the ring based on the `current-buffer'."
  (interactive)
  (gs-buf-ring-previous
   (gs-buf-get-ring-for-buffer)))

(defun gs-buf-ring-next (ring-name)
  "Move to the next buffer in the buffer ring identified by RING-NAME.
Uses the name of the current buffer as the current location in the ring."
  (interactive)
  (gs-buf-switch-to-ring-buffer
   (ring-next (gs-buf-get-ring ring-name) (buffer-name)) ring-name))

(defun gs-buf-ring-previous (ring-name)
  "Move to the previous buffer in the buffer ring identified by RING-NAME."
  (interactive)
  (gs-buf-switch-to-ring-buffer
   (ring-previous (gs-buf-get-ring ring-name) (buffer-name)) ring-name))

;;----------------------------------------------------------------
;; Select Buffer configuration functions.
;;----------------------------------------------------------------

(defun gs-buf-get-config-for-buffer (&optional buffer)
  "Find the associated buffer config name for the BUFFER.
Uses `current-buffer' if BUFFER is not given."
  (gs-buf-get-config-name-for-type
   (gs-buf-get-buffer-type (or buffer (current-buffer)))))

(defun gs-buf-get-config-name-for-type (name)
  "Return the configuration with NAME."
  (cdr (assoc name gs-buf-auto-types)))

(defun gs-buf-get-select-config (name)
  "Return the configuration with NAME."
  (cdar (seq-filter (lambda (x) (eq (alist-get :name x) name))
                    gs-buf-configurations)))

(defun gs-buf-find-custom-type (&optional buffer)
  "Search the gs-fun-buffer-types for a configuration match with a BUFFER.
Returns the buffer type keyword if there is a match.
Uses the current buffer if the buffer is not given.
selects the first match found."
  (let ((buffer (or buffer (current-buffer)) ))
    (car (map-filter
          (lambda (_ config)
            (gs-buf-is-buffer-a?
             buffer
             (gs-buf-get-select-config config)))
          gs-buf-buffer-types))))

(defun gs-buf-get-buffer-type (&optional buffer)
  "Determine the buffer type of the current buffer.
Uses current buffer if BUFFER not given.

Searches custom types first, then the basic buffer types
which are much simpler tests."
  (let ((buf-type (car (gs-buf-find-custom-type buffer))))
    (if buf-type
        buf-type
      (gs-buf-get-basic-buffer-type buffer))))

(defun gs-buf-get-basic-buffer-type (&optional buffer)
  "Determine the basic buffer type of the current buffer.
Uses current buffer if BUFFER not given."
  (let* ((buffer (or buffer (current-buffer)))
         (buf-list (list buffer)))
    (cond
     ((< 0 (length (gs-buf-file-buffers buf-list))) :file)
     ((< 0 (length (gs-buf-buffers-with-file-or-process buf-list))) :process)
     ((< 0 (length (gs-buf-buffers-with-dired buf-list))) :dired)
     ((< 0 (length (gs-buf-buffers-that-are-special buf-list))) :special)
     ((< 0 (length (gs-buf-popper-buffers buf-list))) :popper)
     ((< 0 (length (gs-buf-buffers-with-a-shell buf-list))) :shell)
     ((< 0 (length (gs-buf-buffers-with-a-repl buf-list))) :repl))))

(defun gs-buf-get-select-config-names ()
  "Give a list of the buffer-configuration names."
  (mapcar (lambda (c) (alist-get :name c))
          gs-buf-configurations))

;;------------------------------------------------------------
;; Buffer select and grid-select
;;------------------------------------------------------------

(cl-defun gs-buf-buffer-grid-select (&key items action action-list
                                    history-key current-item
                                    column-width grid-face
                                    current-face empty-face
                                    auto-select)
  "A grid select with all the buffer defaults set.
This way we only really need ITEMS, ACTION and ACTION-LIST as desired.
See the documentation for the function `grid-select' for all the details
on the rest. HISTORY-KEY, CURRENT-ITEM, COLUMN-WIDTH, GRID-FACE, CURRENT-FACE,
EMPTY-FACE and AUTO-SELECT"
  (interactive)
  (grid-select :items items
               :action action
               ;; get the value of action-list as needed.
               :action-list action-list
               :history-key (or history-key :buffer)
               :current-item  (or current-item (buffer-name))
               :column-width (or column-width gs-buf-name-column-size)
               :grid-face (or grid-face gs-buf-goto-buffer-grid-face)
               :current-face (or current-face gs-buf-goto-buffer-current-face)
               :empty-face (or empty-face gs-buf-goto-buffer-empty-face)
               :auto-select (or auto-select gs-buf-auto-select)))

;; This is no longer used leaving in case someone wants it. See above.
(cl-defun gs-buf--select (&key action action-list
                         buffer-type
                         not-visible only-visible
                         in-modes not-in-modes
                         in-names not-in-names
                         no-popper not-current)
  "Give a `grid-select' for the list of buffers asked for.
ACTION is the action function to use for the buffers. ACTION-LIST is the
action list to use. The default action is defined in
gs-buf-defaut-buffer-action SOURCE defaults to `gs-buf-buffer-source'. If

See: `gs-buf-buffers' and `gs-buf-buffer-names' for a full explanation of the
values for BUFFER-TYPE, NOT-VISIBLE, ONLY-VISIBLE and NO-POPPER. Possible
types for BUFFER-TYPE are :file, :file-or-process, :dired, :file-or-dired,
:shell, :repl, :popper, and :special.

NOT-VISIBLE and NO-POPPER will further filter the list to remove visible
buffers and popper buffers if they are set to true. NOT-CURRENT will
eliminate the current buffer from the list if present. Optional argument
IN-MODES and NOT-IN-MODES will search the mode list given. Likewise the
IN-NAMES and NOT-IN-NAMES will search the name/regex list given."
  (interactive)
  (message "Switch to buffer.")
  (gs-buf-buffer-grid-select
   :items (gs-buf-buffer-names
           :buffer-type buffer-type
           :not-visible not-visible
           :only-visible only-visible
           :no-popper no-popper
           :not-current not-current
           :in-names in-names
           :not-in-names not-in-names
           :in-modes in-modes
           :not-in-modes not-in-modes)
   :action action
   :action-list action-list))

;;---------------------------------------------------------------
;; Buffer lists from sources.
;;---------------------------------------------------------------

(defun gs-buf-get-list-or-value (variable)
  "If VARIABLE is a symbol get it's value."
  (if (listp variable)
      variable
    (symbol-value variable)))

(defun gs-buf-buffer-names-with-config (config)
  "For convenience. Use CONFIG to get buffer names."
  (let-alist config
    (gs-buf-buffer-names :source .:source
                   :buffer-type .:buffer-type
                   :not-visible .:not-visible
                   :only-visible .:only-visible
                   :in-names (gs-buf-get-list-or-value .:in-names)
                   :not-in-names (gs-buf-get-list-or-value .:not-in-names)
                   :in-modes (gs-buf-get-list-or-value .:in-modes)
                   :not-in-modes (gs-buf-get-list-or-value .:not-in-modes)
                   :not-current .:not-current
                   :no-popper .:no-popper)))

(cl-defun gs-buf-buffer-names (&key source buffer-type
                              no-popper not-visible only-visible
                              in-modes not-in-modes
                              in-names not-in-names
                              not-current)
  "Give a list of buffer names from SOURCE.
SOURCE will default to `gs-buf-buffer-source'. Filter the list accordingly.
SOURCE should be :all or nil, :project, :projectile, or :perspective
BUFFER-TYPE can have one of several values:

:file will return only buffers with files.
:file-or-process will return buffers with files or processes.
:dired will return only buffers in `dired-mode'.
:file-or-dired will return only buffers with files or Dired.
:shell will return buffers with a `shell-mode' as defined in the
variable `gs-buf-shell-modes'.
:repl will return buffers with a repl-mode as defined in the
variable `gs-buf-repl-modes'
:popper will return only popper buffers.
:special is a list of modes that usually includes `message-mode',
`special-mode' and `backtrace-mode'. These modes are kept in
the variable `gs-buf-special-modes'.

NOT-CURRENT will eliminate the current buffer from the list.
NOT-VISIBLE will filter out all visible buffers from the list.
ONLY-VISIBLE will filter out all non-visible buffers from the list.

NO-POPPER will remove any popper buffers from the list."
  (let* ((no-popper (or no-popper gs-buf-no-popper)))
    (delete nil
            (mapcar #'buffer-name
                    (gs-buf-buffers :source source
                              :buffer-type buffer-type
                              :no-popper no-popper
                              :not-visible not-visible
                              :only-visible only-visible
                              :in-names in-names
                              :not-in-names not-in-names
                              :in-modes in-modes
                              :not-in-modes not-in-modes
                              :not-current not-current)))))

(defun gs-buf-buffers-with-config (config)
  "For convenience. Use CONFIG to get buffers."
  (let-alist config
    (gs-buf-buffers :source .:source
              :buffer-type .:buffer-type
              :not-visible .:not-visible
              :only-visible .:only-visible
              :in-names (gs-buf-get-list-or-value .:in-names)
              :not-in-names (gs-buf-get-list-or-value .:not-in-names)
              :in-modes (gs-buf-get-list-or-value .:in-modes)
              :not-in-modes (gs-buf-get-list-or-value .:not-in-modes)
              :not-current .:not-current
              :no-popper .:no-popper)))

(cl-defun gs-buf-buffers (&key
                    source buffer-type
                    not-visible only-visible
                    no-popper not-current
                    in-modes not-in-modes
                    in-names not-in-names)
  "Give a list of buffers from SOURCE.
SOURCE will default to `gs-buf-buffer-source'. Filter the list accordingly.
This happens at the beginning so the following buffer-type filters
also still apply.

BUFFER-TYPE can have one of several values:
:file will return only buffers with files.
:file-or-process will return buffers with files or processes.
:dired will return buffers with `dired-mode'.
:file-or-dired will return only buffers with files or Dired.
:shell will return buffers with a `shell-mode' as defined in the
variable `gs-buf-shell-modes'.
:repl will return buffers with a repl-mode as defined in the
variable `gs-buf-repl-modes'.
:popper will return only popper buffers.
:special will return buffers which match the modes listed in
`gs-buf-special-modes-list'. The default is `message-mode', `special-mode'
and `backtrace-mode'. This should include the compile-log and warnings
as they use the `special-mode'.

After the buffers have been filtered by one of the above, they
can then also be subjected to further filtering.

IN-MODES and NOT-IN-MODES should be a list of mode symbols.
IN-NAMES and not NOT-IN-NAMES should be list of text names or regexes.
Both of these filters happen just after the BUFFER-TYPE filters.

NOT-CURRENT will eliminate the current buffer from the list.
NO-POPPER will filter out any popper buffers in the list.
NOT-VISIBLE will filter out all visible buffers from the list.
ONLY-VISIBLE will filter out all non-visible buffers from the list."
  
  (let* ((buffers (gs-buf-buffers-from-source source)))

    (gs-buf-filter-buffers buffers
                     :buffer-type buffer-type
                     :not-visible not-visible
                     :only-visible only-visible
                     :no-popper no-popper
                     :not-current not-current
                     :in-modes in-modes
                     :in-modes not-in-modes
                     :in-names in-names
                     :not-in-names not-in-names)))

(defun gs-buf-is-buffer-a? (buffer configuration)
  "Filter a BUFFER WITH a CONFIGURATION to see if it matches.
Wrapper function to `gs-buf-filter-buffers' to help identify
the type of buffer we are visiting by filtering it.
Returns t if buffer is a match for the configuration given."
  (let-alist configuration
    (< 0 (length
          (gs-buf-filter-buffers (list buffer)
                           :buffer-type .:buffer-type
                           :not-visible .:not-visible
                           :only-visible .:only-visible
                           :no-popper .:no-popper
                           :not-current nil
                           :in-modes .:in-modes
                           :in-modes .:not-in-modes
                           :in-names .:in-names
                           :not-in-names .:tot-in-names)))))

(cl-defun gs-buf-filter-buffers (buffers &key source buffer-type
                                   not-visible only-visible
                                   no-popper not-current
                                   in-modes not-in-modes
                                   in-names not-in-names)
  "Filter a list of BUFFERS.

SOURCE is an over-ride value for the popper buffer filter.
BUFFER-TYPE can have one of several values:
:file will return only buffers with files.
:file-or-process will return buffers with files or processes.
:dired will return buffers with `dired-mode'.
:file-or-dired will return only buffers with files or Dired.
:shell will return buffers with a `shell-mode' as defined in the
variable `gs-buf-shell-modes'.
:repl will return buffers with a repl-mode as defined in the
variable `gs-buf-repl-modes'.
:popper wil return only popper buffers.
:special will return buffers which match the modes listed in
`gs-buf-special-modes-list'. The default is `message-mode', `special-mode'
and `backtrace-mode'. This should include the compile-log and warnings
as they use the `special-mode'.

After the buffers have been filtered by one of the above, they
can then also be subjected to further filtering.

IN-MODES and NOT-IN-MODES should be a list of mode symbols.
IN-NAMES and not NOT-IN-NAMES should be list of text names or regexes.
Both of these filters happen just after the BUFFER-TYPE filters.

NOT-CURRENT will eliminate the current buffer from the list.
NO-POPPER will filter out any popper buffers in the list.
NOT-VISIBLE will filter out all visible buffers from the list.
ONLY-VISIBLE will filter out all non-visible buffers from the list."
  
  (let* ((no-popper (or no-popper gs-buf-no-popper))
         (no-popper (if (eq buffer-type :popper) 0 no-popper))
         (no-popper (if (and no-popper
                             (not (numberp no-popper))) 1 0))
         (no-popper (cond ((< 0 no-popper ) t)
                          ((> 1 no-popper ) nil)))

         (filtered-buffers
          (cond
           ((eq :file buffer-type) (gs-buf-file-buffers  buffers))
           ((eq :file-or-process buffer-type)
            (gs-buf-buffers-with-file-or-process buffers))
           ((eq :dired buffer-type)
            (gs-buf-buffers-with-dired buffers))
           ((eq :file-or-dired buffer-type)
            (gs-buf-buffers-with-file-or-dired buffers))
           ((eq :special buffer-type)
            (gs-buf-buffers-that-are-special buffers))
           ((eq :shell buffer-type)
            (gs-buf-buffers-with-a-shell buffers))
           ((eq :repl buffer-type)
            (gs-buf-buffers-with-a-repl buffers))
           ((eq :shell-or-repl buffer-type)
            (gs-buf-buffers-with-a-shell-or-repl buffers))
           ((eq :popper buffer-type)
            (gs-buf-popper-buffers buffers source))
           (t buffers)))
         (filtered-buffers (if in-modes
                               (gs-buf-buffers-with-mode-in-list
                                filtered-buffers in-modes)
                             filtered-buffers))
         (filtered-buffers (if not-in-modes
                               (gs-buf-buffers-without-mode-in-list
                                filtered-buffers not-in-modes)
                             filtered-buffers))
         (filtered-buffers (if in-names
                               (gs-buf-buffers-with-name-in-list
                                filtered-buffers in-names)
                             filtered-buffers))
         (filtered-buffers (if not-in-names
                               (gs-buf-buffers-without-name-in-list
                                filtered-buffers not-in-names)
                             filtered-buffers))
         (filtered-buffers (if no-popper
                               (gs-buf-buffers-not-in-popper filtered-buffers)
                             filtered-buffers))
         (filtered-buffers (if not-current
                               (delete (current-buffer) filtered-buffers)
                             filtered-buffers))
         (filtered-buffers (if only-visible
                               (gs-buf-buffers-only-visible filtered-buffers)
                             filtered-buffers)))
    (if (and not-visible (not only-visible))
        (gs-buf-buffers-not-visible filtered-buffers)
      filtered-buffers)))

(defun gs-buf-buffers-from-source (&optional source)
  "Retrieve buffer list from SOURCE.
Sources are :all or nil, :perspective :projectile and :project."
  (let ((source (or source gs-buf-buffer-source)))
    (cond
     ((equal :all source) (buffer-list))
     ((and (fboundp gs-buf-persp-source)
           (boundp 'persp-mode)
           persp-mode
           (equal :perspective source))
      (funcall gs-buf-persp-source))
     ((and (fboundp gs-buf-projectile-source)
           (boundp 'projectile-mode)
           projectile-mode
           (equal :projectile source))
      (funcall gs-buf-projectile-source))
     ((and (fboundp 'project-buffers)
           (project-current)
           (equal :project source))
      (project-buffers (project-current)))
     (t (buffer-list)))))

(defun gs-buf-popper-buffers-from-source (&optional source)
  "Get a list of the Popper buffers in the popper group for SOURCE.
The default is to let Popper use it's settings for SOURCE it it's
`popper-group-function'."

  (if (not gs-buf-popper-source)
      '()
    ;; Adapted from popper code. Only groups buried buffers.
    ;; open buffers don't know their group.
    (let* ((source (or source gs-buf-buffer-source))
           (group-function
            (cond
             ((and (boundp 'persp-mode)
                   persp-mode
                   (equal :perspective source)) #'popper-group-by-perspective)
             ((and (boundp 'projectile-mode)
                   (equal :projectile source)) #'popper-group-by-projectile)
             ((equal :project source) #'popper-group-by-project)
             (t nil)))
           (group (when group-function
                    (funcall group-function))))
      
      ;; Get them by group and add in the open ones.
      (append
       (mapcar #'cdr
               (alist-get group popper-buried-popup-alist nil nil 'equal))
       (mapcar #'cdr popper-open-popup-alist)))))

;;--------------------------------------------------------------------
;; The buffer filters.
;;--------------------------------------------------------------------
(defun gs-buf-buffer-mode (&optional buffer-or-name)
  "Returns the major mode associated with a buffer.
If BUFFER-OR-NAME is nil return current buffer's mode."
  (buffer-local-value 'major-mode
                      (if buffer-or-name
                          (get-buffer buffer-or-name)
                        (current-buffer))))

(defun gs-buf-file-buffers (buffers)
  "Returns a list of BUFFERS visiting files."
  (cl-remove-if-not (lambda (b) (buffer-file-name b))
                    buffers))

(defun gs-buf-buffers-with-file-or-process (buffers)
  "Return only those BUFFERS with files or processes."
  (cl-remove-if-not (lambda (b) (or (buffer-file-name b)
                               (get-buffer-process b)))
                    buffers))

(defun gs-buf-buffers-with-dired (buffers)
  "Return only those BUFFERS with `dired-mode'."
  (cl-remove-if-not (lambda (b) (eq (gs-buf-buffer-mode b) 'dired-mode))
                    buffers))

(defun gs-buf-buffers-with-file-or-dired (buffers)
  "Return only those BUFFERS with files or Dired."
  (cl-remove-if-not (lambda (b) (or (buffer-file-name b)
                               (eq (gs-buf-buffer-mode b) 'dired-mode)))
                    buffers))

(defun gs-buf-popper-buffers (buffers &optional source)
  "Filter BUFFERS against the popper buffers for matches from SOURCE."
  (let ((popper-buffers (gs-buf-popper-buffers-from-source source)))
    (cl-remove-if-not (lambda (buffer)
                        (cl-some (lambda (pb)
                                   (eq buffer pb))
                                 popper-buffers))
                      buffers)))

(defun gs-buf-buffers-not-visible (buffers)
  "Return only those BUFFERS that are NOT visible."
  (cl-remove-if (lambda (b) (get-buffer-window b))
                buffers))

(defun gs-buf-buffers-only-visible (buffers)
  "Return only those BUFFERS that are visible."
  (cl-remove-if-not (lambda (b) (get-buffer-window b))
                    buffers))

(defun gs-buf-find-buffer-mode (mode-list buffer)
  "A predicate to test if a BUFFER's mode is in a MODE-LIST."
  (cl-some (lambda (mode)
             (eq (gs-buf-buffer-mode buffer) mode))
           mode-list) )

(defun gs-buf-buffers-with-mode-in-list (buffers mode-list)
  "Return only those BUFFERS with modes in MODE-LIST.
MODE-LIST is a list of modes to compare against."
  (cl-remove-if-not (apply-partially 'gs-buf-find-buffer-mode mode-list )
                    buffers))

(defun gs-buf-buffers-without-mode-in-list (buffers mode-list)
  "Return only those BUFFERS with modes in MODE-LIST.
MODE-LIST is a list of modes to compare against."
  (cl-remove-if(apply-partially 'gs-buf-find-buffer-mode mode-list )
               buffers))

(defun gs-buf-name-has-match-in-list (name-list name)
  "Find if NAME has a regex match in NAME-LIST."
  (< 0 (length
        (seq-filter (lambda (r) (string-match r name))
                    name-list))))

(defun gs-buf-buffers-with-name-in-list (buffers name-list)
  "Return only those BUFFERS with modes in NAME-LIST.
NAME-LIST is a list of names or regexes to compare against."
  (cl-remove-if-not (apply-partially
                     #'gs-buf-name-has-match-in-list
                     name-list)
                    buffers))

(defun gs-buf-buffers-without-name-in-list (buffers name-list)
  "Return only those BUFFERS with modes in NAME-LIST.
NAME-LIST is a list of names or regexes to compare against."
  (cl-remove-if (apply-partially
                 #'gs-buf-name-has-match-in-list
                 name-list)
                buffers))

(defun gs-buf-buffers-that-are-special (buffers)
  "Return only those BUFFERS with shell like modes.
The mode list is defined in `gs-buf-special-modes'."
  (gs-buf-buffers-with-mode-in-list buffers gs-buf-special-modes))

(defun gs-buf-buffers-with-a-shell (buffers)
  "Return only those BUFFERS with shell like modes.
The mode list is defined in `gs-buf-shell-modes'."
  (gs-buf-buffers-with-mode-in-list buffers gs-buf-shell-modes))

(defun gs-buf-buffers-with-a-repl (buffers)
  "Return only those BUFFERS with shell like modes.
The mode list is defined in `gs-buf-repl-modes'."
  (gs-buf-buffers-with-mode-in-list buffers gs-buf-repl-modes))

(defun gs-buf-buffers-with-a-shell-or-repl (buffers)
  "Return only those BUFFERS with shell like modes.
The mode list is defined in `gs-buf-repl-modes'."
  (append (gs-buf-buffers-with-mode-in-list buffers gs-buf-repl-modes)
          (gs-buf-buffers-with-mode-in-list buffers gs-buf-shell-modes)))

(defun gs-buf-buffers-not-in-popper (buffers)
  "Return only those BUFFERS with eshell or shell.
MODE-LIST is a list of modes to compare against."
  (let ((popper-buffer-list (gs-buf-popper-buffers-from-source)))
    (cl-remove-if (lambda (b)
                    (cl-some (lambda (x)
                               (equal x b))
                             popper-buffer-list))
                  buffers)))

;;----------------------------------------------------------------
;; Buffer helper functions.
;;----------------------------------------------------------------

(defun gs-buf-find-file ()
  "Find a file with a prompt.
Can be called programmatically, to get the
same behavior as \='find-file\=' interactive."
  (find-file-read-args "Find file: "
                       (confirm-nonexistent-file-or-buffer)))

(defun gs-buf-switch-to-buffer (buffer-name)
  "Switch to buffer with BUFFER-NAME.
If buffer has a window go to that window instead of bringing
the buffer here."
  (let ((window (get-buffer-window (get-buffer buffer-name))))
    (if window
        (select-window window)
      (switch-to-buffer buffer-name))))

(defun gs-buf-get-buffer-names (buffers)
  "Return a list of the BUFFERS names."
  (mapcar #'buffer-name buffers))

;;------------------------------------------------------------------
;; Buffer rings.
;;------------------------------------------------------------------

;; These mirror the configurations but as populated rings
;; of buffer names.

;; They need to be re-populated when the buffer-list
;; changes, or there is a persp-switch, persp-topic-create, or a
;; projectile switch.
;;
;;-------------------------------------------------------------------
;; Ring creation.
;;-------------------------------------------------------------------

(defun gs-buf-make-buffer-ring (ring-config)
  "Make a cons of name and a ring made with items created with RING-CONFIG."
  (let* ((name (alist-get :name ring-config))
         (items (gs-buf-get-buffer-ring-items ring-config)))
    (cons name (gs-buf--make-a-ring items))))

(defun gs-buf--make-a-ring (items)
  "Make a ring of ITEMS."
  (let ((ring (make-ring (+ 1 (length items)))))
    (mapc (lambda (item)
            (ring-insert ring item))
          items)
    ring))

(defun gs-buf-make-buffer-rings ()
  "Create a list of buffer rings that can be cycled through.
Uses the configurations in buffer-ring-configurations to create
a list of rings with names.

This should be done after `buffer-list' changes, switching or creating
perspectives, projects or projectiles.
The rings will re-populate according to their source."
  (setq gs-buf-rings
        (mapcar #'gs-buf-make-buffer-ring
                gs-buf-configurations)))

(cl-defun gs-buf-get-buffer-ring-items (config)
  "Get the items for a buffer cycling ring from the new `buffer-list'.
Using the CONFIG given, retrieve a list of buffer names."
  (grid-select-recent-list-order
   (gs-buf-buffer-names-with-config config) :buffer nil))

;;---------------------------------------
;; ring helpers.
;;---------------------------------------

(defun gs-buf-get-ring-for-buffer (&optional buffer)
  "Find the associated ring name for the current BUFFER.
Uses the current buffer if buffer not given."
  (gs-buf-get-config-name-for-type
   (gs-buf-get-buffer-type (or buffer (current-buffer)))))

(defun gs-buf-get-ring (name)
  "Return the ring with NAME."
  (cdr (assoc name gs-buf-rings)))

(defun gs-buf-popper-next-prev (buffer-name)
  "Bury all popper buffers and Toggle BUFFER-NAME.
This has the net effect of cycling through the popper buffers."
  (if (not gs-buf-popper-source)
      (message "GS-buf: Popper is not available.")
    (progn
      (popper--bury-all)
      (popper-toggle buffer-name))))

(defun gs-buf-get-ring-action (ring-name)
  "Get the action function for next and previous for a RING-NAME.
If the ring's configuration uses popper we use `gs-buf-popper-next-prev'.
If it is not popper we use switch to buffer."
  (let ((fn (alist-get :ring-fn (gs-buf-get-select-config  ring-name))))
    (if fn fn
      gs-buf-ring-switch-fn)))

(defun gs-buf-switch-to-ring-buffer (buffer ring-name)
  "Call the the proper function to switch to BUFFER.
Using RING-NAME ask for the proper function to use."
  (funcall (gs-buf-get-ring-action ring-name) buffer))

;;---------------------------------------------------------------
;; Popper helpers
;; popper open, close and toggle.
;;---------------------------------------------------------------

(cl-defun gs-buf-get-a-buffer (buffer prompt
                                &key grid-select source
                                buffer-type
                                not-visible only-visible
                                no-popper not-current)
  "Get a buffer one way or another.
This is a prompt if all else fails.
If BUFFER is given, sweet! If not get a list of buffers according to the
criteria given. If there is only one, then that buffer will be used. If
more than one `completing-read' will use PROMPT unless GRID-SELECT is
true. For SOURCE, BUFFER-TYPE, NO-POPPER, NOT-VISIBLE
ONLY-VISIBLE AND NOT-CURRENT see the documentation for `gs-buf-buffers'."
  (let* ((buffer-list (when (not buffer)
                        (gs-buf-buffer-names :source source
                                       :buffer-type buffer-type
                                       :no-popper no-popper
                                       :not-current not-current
                                       :only-visible only-visible
                                       :not-visible not-visible)))
         (buffer (if buffer
                     buffer
                   (if (eq 1 (length buffer-list))
                       (car buffer-list)
                     nil))))
    
    (if (not buffer)
        (if grid-select
            (grid-select :items buffer-list)
          (completing-read prompt
                           buffer-list t))
      buffer)))

(defun gs-buf-popper-open (&optional buffer grid-select buffer-type)
  "Action function for loading a popper BUFFER when found.
Pop BUFFER given, if not given look in in the `buffer-list.'
If there is only one item, use it. If there is more prompt
with the list using `completing-read' or GRID-SELECT if true.
If BUFFER-TYPE is given the popper choices will be filtered
accorindingly."
  (interactive)
  (if (not gs-buf-popper-source)
      (message "GS-buf: Popper is not available.")
    (let* ((buffer (gs-buf-get-a-buffer buffer "Buffer to pop: "
                                  :buffer-type buffer-type
                                  :not-current t
                                  :not-visible t
                                  :grid-select grid-select)))
      
      (when buffer
        (if (buffer-live-p (get-buffer buffer))
            (display-buffer buffer)
          (with-current-buffer buffer
            (run-hooks 'popper-open-popup-hook)))))))

(defun gs-buf-popper-close (&optional buffer grid-select buffer-type)
  "Close a popper BUFFER if it is displayed.
If true GRID-SELECT will be used instead of `completing-read.'
Choices will be filter according to BUFFER-TYPE if given."
  (interactive)
  (if (not gs-buf-popper-source)
      (message "GS-buf: Popper is not available.")
    (let* ((buffer (gs-buf-get-a-buffer buffer "Buffer to pop: "
                                  :buffer-type buffer-type
                                  :only-visible t
                                  :grid-select grid-select))
           (window (get-buffer-window buffer)))
      
      (when window
        (popper--delete-popup (get-buffer-window buffer))))))

(defun gs-buf-popper-toggle (&optional buffer grid-select buffer-type)
  "Open or close a popper BUFFER.
If true GRID-SELECT will be used instead of `completing-read.'
Choices will be filter in accordance with BUFFER-TYPE."
  (interactive)
  (if (not gs-buf-popper-source)
      (message "GS-buf: Popper is not available.")
    (let* ((buffer (gs-buf-get-a-buffer buffer "Buffer to pop: "
                                  :buffer-type buffer-type
                                  :only-visible t
                                  :grid-select grid-select))
           (window (get-buffer-window buffer)))
      
      (if window
          (popper--delete-popup window)
        (gs-buf-popper-open buffer)))))

(provide 'gs-buf)
;;; gs-buf.el ends here.
