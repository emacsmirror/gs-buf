;;; gs-fun.el --- Grid-Select fun functions  -*- lexical-binding:t -*-

;; Author: Erica Lina Qi (Zenie) <EricaLinaQi@posteo.com>
;; Copyright (C) 2025 Erica Lina Qi <EricaLinaQi@posteo.com>
;;
;; Package-Requires: ((emacs "29.1") (perspective "2.20") (popper "0.4.8") (f "0.21.0"))
;; Keywords: convenience
;; URL: https://codeberg.org/ZeniesQis/gs-fun.git.el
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
;; If you have Rrepo installed then there is an additional function for
;; rrepo that allows rrepo to use Topics. It will try to look up a
;; topic with the path to the repo's install path. If it finds it,
;; rrepo will use that Topic. If it doesn't find a matching topic it
;; uses the Quick Topic, Filling in the name and path with the repo's
;; install-id and path. It is only necessary to choose a spawn-template.
;;
;; gs-fun-repo-select-and-go is a good candidate for the select topics action
;; list. It provides a list of known installed repositories managed by
;; Rrepo that do not have topics defined for them. When selected they
;; take the quick-topic path and create a new perspective on that repo.
;;
;; To add it to the action list do this.
;;
;; (setq persp-topics-action-list
;;       (append persp-topics-action-list
;;         '(Repos! . gs-fun-repo-select-and-go)))
;;
;; Everything here uses grid-select.  There are also a few nice
;; faces that work well with Grid-Select
;;
;; All of these functions use the buffer names and get the buffer from
;; the names as needed.
;;
;;  - gs-fun-select-buffer
;;  - gs-fun-select-buffer-config
;;  - gs-fun-auto-select-buffer
;;  - gs-fun--select-buffer
;;  - gs-fun-kill-buffers

;;  - gs-fun-buffers
;;  - gs-fun-buffers-with-config
;;  - gs-fun-buffer-names
;;  - gs-fun-buffer-names-with-config

;;  - gs-fun-auto-next-ring-buffer
;;  - gs-fun-auto-previous-ring-buffer
;;  - gs-fun-next-ring-buffer
;;  - gs-fun-previous-ring-buffer

;;  - gs-fun-windows
;;  - gs-fun-window-actions - the same as the gs-fun-windows function but
;;     uses grid-select-actions instead of a cond.

;;  - gs-fun-repo-select-and-go  - Select from installed Rrepos that don't have
;;                           topics.
;;  - :rrepo-persp-this    - for the Rrepo-installed-mode keymap
;;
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

(defvar gs-fun-default-buffer-action 'gs-fun-switch-to-buffer
  "The default action for the `gs-fun-select-buffer' function.")

(defvar gs-fun-buffer-actions '((Popper! . gs-fun-toggle-popper-buffer)
                          (Find! . gs-fun-find-file)
                          (Consult! . consult-buffer)
                          (Kill! . gs-fun-kill-buffers))
  "Actions for the goto buffer selects.")

(defvar gs-fun-popper-actions '((Bury-all! . popper--bury-all)
                          (Open-all! . popper--open-all))
  "The action list to append to the `gs-fun-toggle-popper-buffers' `grid-select'.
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

;; Screenshots and screen capture settings.

(defvar gs-fun-ffmpeg-capture-dir "~/Documents/Pictures"
  "Default directory to put video captures.")

(defvar gs-fun-ffmpeg-capture-buffer "*gs-fun-ffmpeg-capture*"
  "The buffer name to run ffmpeg in when capturing the screen.")

(defvar gs-fun-screenshot-buffer "*gs-fun-screenshot*"
  "The buffer name to run the screenshot command.")

(defvar gs-fun-video-screen-size "1920x1080"
  "The size of your video screen for ffmpeg.")

(defvar gs-fun-ffmpeg-capture-process nil
  "The process of the ffmpeg capture.
This is so we can send it
a 'Stop and delete it.")
(defvar gs-fun-screenshot-dir "~/Documents/Pictures"
  "The default directory for screenshots.")

(defvar gs-fun-screenshot-delay 10
  "The default delay time before taking a screenshot.")

(defvar gs-fun-screen-capture-delay 0
  "The delay to wait before starting ffmpeg for a screen capture.")

(defvar gs-fun-default-screenshot-fn 'gs-fun-image-magick-scrot
  "The default screen shot function for `gs-fun-lazy-scrot'.")

(defvar gs-fun-default-image-extension ".png"
  "The defult image extension to use for screen shots.")

(defvar gs-fun-default-video-extension ".mp4"
  "The defult file extension to use for screen capture.")

(defvar gs-fun-default-screenshot-type :fullscreen
  "The default screenshot type.")

(defvar gs-fun-screenshot-types '(:fullscreen :current-window :select-window)
  "The types of screenshots currently available.")

(defvar gs-fun-active-window-buffer "*gs-fun-active-windows*"
  "The buffer to use when running wmctrl to get active windows.")

(defvar gs-fun-ffmpeg-buffer "*gs-fun-ffmpeg*"
  "The buffer to use when running ffmpeg.")

;;-----------------------------------------------------------------
;; Filtering buffer lists.

(defvar gs-fun-shell-modes '(eshell-mode shell-mode term-mode vterm-mode))
(defvar gs-fun-special-modes '(message-mode special-mode backtrace-mode))

(defvar gs-fun-repl-modes '(ielm-mode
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

(defvar gs-fun-buffer-select-configurations
  '(((:name . repls)
     (:action . gs-fun-popper-toggle)
     (:popper-source . t)
     (:buffer-type . :repl))
    
    ((:name . shells)
     (:action . gs-fun-popper-toggle)
     (:popper-source . t)
     (:buffer-type . :shell))
    
    ((:name . shells-or-repls)
     (:action . gs-fun-popper-toggle)
     (:popper-source . t)
     (:buffer-type . :shell-or-repl))
    
    ((:name . special)
     (:action . gs-fun-switch-to-buffer)
     (:popper-source . t)
     (:buffer-type . :special)
     (:not-current . t))

    ((:name . popper)
     (:action . gs-fun-popper-toggle)
     (:action-list . gs-fun-popper-actions)
     (:popper-source . t))
    
    ;; non-popper
    
    ((:name . files)
     (:action . gs-fun-switch-to-buffer)
     (:buffer-type . :file)
     (:no-popper . t)
     (:not-current . t))
    
    ((:name . dired)
     (:action . gs-fun-switch-to-buffer)
     (:buffer-type . :dired)
     (:no-popper . t)
     (:not-current . t))

    ((:name . files-or-dired)
     (:action . gs-fun-switch-to-buffer)
     (:buffer-type . :file-or-dired)
     (:no-popper . t)
     (:not-current . t))
    
    ((:name . files-or-processes)
     (:action . gs-fun-switch-to-buffer)
     (:buffer-type . :file-or-process)
     (:no-popper . t)
     (:not-current . t))
    
    ((:name . all)
     (:action . gs-fun-switch-to-buffer)
     (:action-list . gs-fun-buffer-actions)
     (:no-popper . t)))

  "Buffer selection configurations for easy list and `grid-select' creation.

:name   - the name of the buffer select configuration.

Possible buffer-list-configuration fields:

For grid-select:
:action .      Action function for `grid-select'
:action-list . List of Action items for `grid-select'. Can be the
symbol name of the variable holding a list or an
actual list..

For retrieval of the buffer list:
:source .        Buffer-list source if not the default.
:popper-source . Ask popper for it's `buffer-list' according to source.
:buffer-type .   :file, :dired, :shell, :repl, :file-or-process,
                 :file-or-dired, :shell-or-repl, and :special.

:not-visible .   If true only non-visible buffers.
:only-visible .  If true only-visible buffers.
:no-popper .     If true, remove popper buffers from the list.
:not-current .   If true omit the current buffer.
:in-names  .     A list of names/regexes to match. Can be a symbol.
:not-in-names .  A list of names to not match.  Can be a symbol.
:in-modes  .     A list of modes to match. Can be a symbol.
:not-in-modes .  A list of modes to not match. Can be a symbol.")

;; buffer type to configuration map.

(defvar gs-fun-buffer-to-configuration-map
  '((:file . files)
    (:process . files-or-processes)
    (:dired . files-or-dired)
    (:repl . shells)
    (:shell . repls)
    (:special . special))
  "A list to associate buffer-type to a buffer-configuration.
the buffer-type keyword for a key
and a buffer configuration name for the value.

This used for both auto-select and auto-next and previous.
The current buffer is identified and the corresponding configuration
name is used to populate the buffer select grid or choose a buffer-ring.")

(defvar gs-fun-buffer-rings nil
  "An alist of actual buffer rings by name.

They are created directly from the `gs-fun-buffer-select-configurations'
and share the same names.

These should be repopulated as needed by different hooks depending upon
your configuration. If you do not use perspectives, project or
projectile the only necessary hook is: `buffer-list-update-hook.' For
Perspectives add `persp-switch-hook', and if you use Persp-topics add
`persp-topics-post-create-hook.' For Projectile use the
`projectile-after-switch-project.' If you use Project I don't know what to
use.")

;;----------------------------------------------------------------
;; Miscellaneous interactive functions.
;;----------------------------------------------------------------

(defun gs-fun-windows ()
  "A `grid-select' to split, balance and delete windows.
Actions are named for single letter selection. The options,
:auto-select and :continue are turned on."
  (interactive)
  (let ((action-list '((|Balance| . balance-windows)
                       (|split-Right| . split-window-right)
                       (|split-beLow| . split-window-below)
                       (|delete-Others| . delete-other-windows)
                       (|Delete| . delete-window)
                       (Up! . windmove-up)
                       (Right! . windmove-right)
                       (Down! . windmove-down)
                       (Left! . windmove-left))))
    
    (grid-select :action-list action-list
                 :auto-select 1
                 :continue 1
                 :grid-face 'grid-select-grid-faceL
                 :current-face 'grid-select-current-faceL
                 :empty-face'grid-select-empty-faceL)))

;;----------------------------------------------------------------
;; Buffer interactive functions.
;;----------------------------------------------------------------

;;Thinking about buffer functions. Perspective has some like bringing a
;;buffer from another perspective, or merging perspectives, and there is
;;the function below that goes to the active window for a buffer instead
;; of bringing it into the active window.


(defun gs-fun-grid-select-buffer-config ()
  "A grid select for the various buffer configurations."
  (interactive)
  (gs-fun-buffer-grid-select :items (gs-fun-get-buffer-config-names)
                       :action #'gs-fun-select-buffer))

(defun gs-fun-auto-select-buffer ()
  "Automatically choose a buffer list for the current buffer.
Looks at the current buffer, determines the type, then
looks to the gs-fun-buffer-to-configuration map to retrieve the
associated buffer configuration and display a select grid with
that configuration."
  (interactive)
  (gs-fun-select-buffer
   (gs-fun-get-buffer-config-for-current-buffer)))

(defun gs-fun-select-buffer (name)
  "Create a `grid-select' using the buffer configuration with NAME."
  (interactive
   (list
    (completing-read "Choose a configuration: "
                     (gs-fun-get-buffer-config-names) nil t)))
  (let-alist (gs-fun-get-buffer-config name)
    (gs-fun-buffer-grid-select
     :items (gs-fun-buffer-names
             :source .:source
             :popper-source .:popper-source
             :buffer-type .:buffer-type
             :not-visible .:not-visible
             :only-visible .:only-visible
             :no-popper .:no-popper
             :not-current .:not-current
             :in-names (gs-fun-get-list-or-value .:in-names)
             :not-in-names (gs-fun-get-list-or-value .:not-in-names)
             :in-modes (gs-fun-get-list-or-value .:in-modes)
             :not-in-modes (gs-fun-get-list-or-value .:not-in-modes))
     :action .:action
     ;; get the value of action-list as needed.
     :action-list (gs-fun-get-list-or-value .:action-list))))

(defun gs-fun-goto-buffer ()
  "Grid select with all buffers from source without popper buffers."
  (interactive)
  (gs-fun-select-buffer 'all))

;;----------------------------------------------------------------
;; Select Buffer configuration functions.
;;----------------------------------------------------------------

(defun gs-fun-get-buffer-config-for-current-buffer ()
  "Find the associated buffer config name for the current buffer."
  (gs-fun-get-buffer-config  (gs-fun-get-current-buffer-type)))

(defun gs-fun-lookup-buffer-config-name (name)
  "Return the buffer-select-configuration with NAME."
  (cdr (assoc name gs-fun-buffer-to-configuration-map)))

(defun gs-fun-get-buffer-config (name)
  "Return the buffer list configuration with NAME."
  (cdar (seq-filter (lambda (x) (eq (alist-get :name x) name))
                    gs-fun-buffer-select-configurations)))

(defun gs-fun-get-current-buffer-type ()
  "Determine the buffer type of the current buffer."
  (let* ((buffer (current-buffer))
         (buf-list (list buffer)))
    (cond
     ((< 0 (length (gs-fun-file-buffers buf-list))) :file)
     ((< 0 (length (gs-fun-buffers-with-file-or-process buf-list))) :process)
     ((< 0 (length (gs-fun-buffers-with-dired buf-list))) :dired)
     ((< 0 (length (gs-fun-buffers-that-are-special buf-list))) :special)
     ((< 0 (length (gs-fun-buffers-with-a-shell buf-list))) :shell)
     ((< 0 (length (gs-fun-buffers-with-a-repl buf-list))) :repl))))

(defun gs-fun-get-buffer-config-names ()
  "Give a list of the buffer-configuration names."
  (mapcar (lambda (c) (alist-get :name c))
          gs-fun-buffer-select-configurations))

(cl-defun gs-fun-buffer-grid-select (&key items action action-list
                                    history-key current-item
                                    column-width grid-face
                                    current-face empty-face
                                    auto-select)
  "A grid select with all the buffer defaults set.
This way we only really need ITEMS, ACTION and ACTION-LIST as desired.
See the documentation for the function `grid-select' for all the details
on the rest. HISTORY-KEY, CURRENT-ITEM, COLUMN-WIDTH, GRID-FACE, CURRENT-FACE,
EMPTY-FACE and AUTO-SELECT"
  (grid-select :items items
               :action action
               ;; get the value of action-list as needed.
               :action-list action-list
               :history-key (or history-key :buffer)
               :current-item  (or current-item (buffer-name))
               :column-width (or column-width gs-fun-buffer-name-column-size)
               :grid-face (or grid-face gs-fun-goto-buffer-grid-face)
               :current-face (or current-face gs-fun-goto-buffer-current-face)
               :empty-face (or empty-face gs-fun-goto-buffer-empty-face)
               :auto-select (or auto-select gs-fun-buffer-auto-select)))

;; This is no longer used leaving in case someone wants it. See above.
(cl-defun gs-fun--select-buffer (&key action action-list
                                source popper-source
                                buffer-type
                                not-visible only-visible
                                in-modes not-in-modes
                                in-names not-in-names
                                no-popper not-current)
  "Give a `grid-select' for the list of buffers asked for.
ACTION is the action function to use for the buffers. ACTION-LIST is the
action list to use. The default action is defined in
gs-fun-defaut-buffer-action SOURCE defaults to `gs-fun-buffer-source'. If
POPPER-SOURCE is true, Popper will be queried with the the same SOURCE.

See: `gs-fun-buffers' and `gs-fun-buffer-names' for a full explanation of the values
for BUFFER-TYPE, NOT-VISIBLE, ONLY-VISIBLE and NO-POPPER. Possible types
for BUFFER-TYPE are :file, :file-or-process, :dired, :file-or-dired,
:shell, :repl and :special.

NOT-VISIBLE and NO-POPPER will further filter the list to remove visible
buffers and popper buffers if they are set to true. NOT-CURRENT will
eliminate the current buffer from the list if present. Optional argument
IN-MODES and NOT-IN-MODES will search the mode list given. Likewise the
IN-NAMES and NOT-IN-NAMES will search the name/regex list given."
  (interactive)
  (message "Switch to buffer.")
  (gs-fun-buffer-grid-select
   :items (gs-fun-buffer-names
           :source source
           :popper-source popper-source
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

(cl-defun gs-fun-kill-buffers (&key source popper-source
                              buffer-type
                              not-visible only-visible no-popper)
  "A recursive function to select and kill buffers.
It will stop when no choice is made.
Give a list of buffer names from SOURCE.
SOURCE will default to `gs-fun-buffer-source'. Filter the list according
to BUFFER-TYPE, NOT-VISIBLE and NO-POPPER and POPPER-SOURCE.
LES indicates file buffers only, FILE-OR-PROCESS true will return
only buffers with files or processes. NO-POPPER will remove any
popper buffers from the list.

Note: This might seem to be a good candidate for using `grid-select's
continue parameter. But that parameter recurses and maintains the
original list. It doesn't know the list has changed outside of it's
little world. So we recurse here."
  (interactive)
  
  (message "Kill Buffers")
  (when (grid-select :items (gs-fun-buffer-names
                             :source source
                             :popper-source popper-source
                             :buffer-type buffer-type
                             :not-visible not-visible
                             :only-visible only-visible
                             :no-popper no-popper)
                     :action 'kill-buffer
                     :column-width gs-fun-buffer-name-column-size
                     :grid-face gs-fun-danger-grid-face
                     :current-face gs-fun-danger-current-face
                     :empty-face gs-fun-danger-empty-face)
    (gs-fun-kill-buffers)))

;;---------------------------------------------------------------
;; Buffer lists from sources.
;;---------------------------------------------------------------

(defun gs-fun-get-list-or-value (variable)
  "If VARIABLE is a symbol get it's value."
  (if (listp variable)
      variable
    (symbol-value variable)))

(defun gs-fun-buffer-names-with-config (config)
  "For convenience. Use CONFIG to get buffer names."
  (let-alist config
    (gs-fun-buffer-names :source .:source
                   :popper-source .:popper-source
                   :buffer-type .:buffer-type
                   :not-visible .:not-visible
                   :only-visible .:only-visible
                   :in-names (gs-fun-get-list-or-value .:in-names)
                   :not-in-names (gs-fun-get-list-or-value .:not-in-names)
                   :in-modes (gs-fun-get-list-or-value .:in-modes)
                   :not-in-modes (gs-fun-get-list-or-value .:not-in-modes)
                   :not-current .:not-current
                   :no-popper .:no-popper)))

(cl-defun gs-fun-buffer-names (&key source popper-source buffer-type
                              no-popper not-visible only-visible
                              in-modes not-in-modes
                              in-names not-in-names
                              not-current)
  "Give a list of buffer names from SOURCE.
SOURCE will default to `gs-fun-buffer-source'. Filter the list accordingly.
SOURCE should be :all or nil, :project, :projectile, or :perspective
POPPER-SOURCE true will query popper for its buffers using SOURCE.
BUFFER-TYPE can have one of several values:

:file will return only buffers with files.
:file-or-process will return buffers with files or processes.
:dired will return only buffers in `dired-mode'.
:file-or-dired will return only buffers with files or Dired.
:shell will return buffers with a `shell-mode' as defined in the
variable `gs-fun-shell-modes'.
:repl will return buffers with a repl-mode as defined in the
variable `gs-fun-repl-modes'
:special is a list of modes that usually includes `message-mode',
`special-mode' and `backtrace-mode'. These modes are kept in
the variable `gs-fun-special-modes'.

NOT-CURRENT will eliminate the current buffer from the list.
NOT-VISIBLE will filter out all visible buffers from the list.
ONLY-VISIBLE will filter out all non-visible buffers from the list.

NO-POPPER will remove any popper buffers from the list."
  (let* ((no-popper (or no-popper gs-fun-no-popper)))
    (delete nil
            (mapcar #'buffer-name
                    (gs-fun-buffers :source source
                              :popper-source popper-source
                              :buffer-type buffer-type
                              :no-popper no-popper
                              :not-visible not-visible
                              :only-visible only-visible
                              :in-names in-names
                              :not-in-names not-in-names
                              :in-modes in-modes
                              :not-in-modes not-in-modes
                              :not-current not-current)))))

(defun gs-fun-buffers-with-config (config)
  "For convenience. Use CONFIG to get buffers."
  (let-alist config
    (gs-fun-buffers :source .:source
              :popper-source .:popper-source
              :buffer-type .:buffer-type
              :not-visible .:not-visible
              :only-visible .:only-visible
              :in-names (gs-fun-get-list-or-value .:in-names)
              :not-in-names (gs-fun-get-list-or-value .:not-in-names)
              :in-modes (gs-fun-get-list-or-value .:in-modes)
              :not-in-modes (gs-fun-get-list-or-value .:not-in-modes)
              :not-current .:not-current
              :no-popper .:no-popper)))

(cl-defun gs-fun-buffers (&key source popper-source buffer-type
                         not-visible only-visible
                         no-popper not-current
                         in-modes not-in-modes
                         in-names not-in-names)
  "Give a list of buffers from SOURCE.
SOURCE will default to `gs-fun-buffer-source'. Filter the list accordingly.
POPPER-SOURCE true, will query popper for its buffers using SOURCE.
This happens at the beginning so the following buffer-type filters
also still apply.

BUFFER-TYPE can have one of several values:
:file will return only buffers with files.
:file-or-process will return buffers with files or processes.
:dired will return buffers with `dired-mode'.
:file-or-dired will return only buffers with files or Dired.
:shell will return buffers with a `shell-mode' as defined in the
variable `gs-fun-shell-modes'.
:repl will return buffers with a repl-mode as defined in the
variable `gs-fun-repl-modes'.
:special will return buffers which match the modes listed in
`gs-fun-special-modes-list'. The default is `message-mode', `special-mode'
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
  
  (let* ((no-popper (or no-popper gs-fun-no-popper))
         (no-popper (if popper-source 0 no-popper))
         (no-popper (if (and no-popper
                             (not (numberp no-popper))) 1 0))
         (no-popper (cond ((< 0 no-popper ) t)
                          ((> 1 no-popper ) nil)))
         (buffers (if popper-source
                      (gs-fun-popper-buffers-from-source source)
                    (gs-fun-buffers-from-source source)))
         
         (filtered-buffers
          (cond
           ((eq :file buffer-type) (gs-fun-file-buffers  buffers))
           ((eq :file-or-process buffer-type)
            (gs-fun-buffers-with-file-or-process buffers))
           ((eq :dired buffer-type)
            (gs-fun-buffers-with-dired buffers))
           ((eq :file-or-dired buffer-type)
            (gs-fun-buffers-with-file-or-dired buffers))
           ((eq :special buffer-type)
            (gs-fun-buffers-that-are-special buffers))
           ((eq :shell buffer-type)
            (gs-fun-buffers-with-a-shell buffers))
           ((eq :repl buffer-type)
            (gs-fun-buffers-with-a-repl buffers))
           ((eq :shell-or-repl buffer-type)
            (gs-fun-buffers-with-a-shell-or-repl buffers))
           (t buffers)))
         (filtered-buffers (if in-modes
                               (gs-fun-buffers-with-mode-in-list
                                filtered-buffers in-modes)
                             filtered-buffers))
         (filtered-buffers (if not-in-modes
                               (gs-fun-buffers-without-mode-in-list
                                filtered-buffers not-in-modes)
                             filtered-buffers))
         (filtered-buffers (if in-names
                               (gs-fun-buffers-with-name-in-list
                                filtered-buffers in-names)
                             filtered-buffers))
         (filtered-buffers (if not-in-names
                               (gs-fun-buffers-without-name-in-list
                                filtered-buffers not-in-names)
                             filtered-buffers))
         (filtered-buffers (if no-popper
                               (gs-fun-buffers-not-in-popper filtered-buffers)
                             filtered-buffers))
         (filtered-buffers (if not-current
                               (delete (current-buffer) filtered-buffers)
                             filtered-buffers))
         (filtered-buffers (if only-visible
                               (gs-fun-buffers-only-visible filtered-buffers)
                             filtered-buffers)))
    (if (and not-visible (not only-visible))
        (gs-fun-buffers-not-visible filtered-buffers)
      filtered-buffers)))

(defun gs-fun-buffers-from-source (&optional source)
  "Retrieve buffer list from SOURCE.
Sources are :all or nil, :perspective :projectile and :project."
  (let ((source (or source gs-fun-buffer-source)))
    (cond
     ((equal :all source) (buffer-list))
     ((equal :perspective source) (persp-get-buffers))
     ((equal :projectile source) (projectile-project-buffers))
     ((equal :project source) (project-buffers (project-current)))
     (t (buffer-list)))) )

(defun gs-fun-popper-buffers-from-source (&optional source)
  "Get a list of the Popper buffers in the popper group for SOURCE.
The default is to let Popper use it's settings for SOURCE it it's
`popper-group-function'."

  ;; adapted from popper code. Only groups buried buffers.
  ;; open buffers don't know their group.
  (let* ((source (or source gs-fun-buffer-source))
         (group-function
          (cond
           ((equal :perspective source) #'popper-group-by-perspective)
           ((equal :projectile source) #'popper-group-by-projectile)
           ((equal :project source) #'popper-group-by-project)
           (t nil)))
         (group (when group-function
                  (funcall group-function))))
    
    ;; add in the open ones.
    (append
     (mapcar #'cdr
             (alist-get group popper-buried-popup-alist nil nil 'equal))
     (mapcar #'cdr popper-open-popup-alist))))

;;--------------------------------------------------------------------
;; The buffer filters.
;;--------------------------------------------------------------------

(defun gs-fun-file-buffers (buffers)
  "Returns a list of BUFFERS visiting files."
  (cl-remove-if-not (lambda (b) (buffer-file-name b))
                    buffers))

(defun gs-fun-buffers-with-file-or-process (buffers)
  "Return only those BUFFERS with files or processes."
  (cl-remove-if-not (lambda (b) (or (buffer-file-name b)
                               (get-buffer-process b)))
                    buffers))

(defun gs-fun-buffers-with-dired (buffers)
  "Return only those BUFFERS with `dired-mode'."
  (cl-remove-if-not (lambda (b) (eq (buffer-mode b) 'dired-mode))
                    buffers))

(defun gs-fun-buffers-with-file-or-dired (buffers)
  "Return only those BUFFERS with files or Dired."
  (cl-remove-if-not (lambda (b) (or (buffer-file-name b)
                               (eq (buffer-mode b) 'dired-mode)))
                    buffers))

(defun gs-fun-buffers-not-visible (buffers)
  "Return only those BUFFERS that are NOT visible."
  (cl-remove-if (lambda (b) (get-buffer-window b))
                buffers))

(defun gs-fun-buffers-only-visible (buffers)
  "Return only those BUFFERS that are visible."
  (cl-remove-if-not (lambda (b) (get-buffer-window b))
                    buffers))

(defun gs-fun-buffers-with-mode-in-list (buffers mode-list)
  "Return only those BUFFERS with modes in MODE-LIST.
MODE-LIST is a list of modes to compare against."
  (cl-remove-if-not (lambda (b)
                      (cl-some (lambda (x)
                                 (eq (buffer-mode b) x))
                               mode-list))
                    buffers))

(defun gs-fun-buffers-without-mode-in-list (buffers mode-list)
  "Return only those BUFFERS with modes in MODE-LIST.
MODE-LIST is a list of modes to compare against."
  (cl-remove-if (lambda (b)
                  (cl-some (lambda (x)
                             (eq (buffer-mode b) x))
                           mode-list))
                buffers))

(defun gs-fun-name-has-match-in-list (name name-list)
  "Find if NAME has a regex match in NAME-LIST."
  (length (seq-filter (lambda (r) (string-match r name))
                      name-list)))

(defun gs-fun-buffers-with-name-in-list (buffers name-list)
  "Return only those BUFFERS with modes in NAME-LIST.
NAME-LIST is a list of names or regexes to compare against."
  (cl-remove-if-not (lambda (b)
                      (gs-fun-name-has-match-in-list
                       b name-list))
                    buffers))

(defun gs-fun-buffers-without-name-in-list (buffers name-list)
  "Return only those BUFFERS with modes in NAME-LIST.
NAME-LIST is a list of names or regexes to compare against."
  (cl-remove-if (lambda (b)
                  (gs-fun-name-has-match-in-list
                   b name-list))
                buffers))

(defun gs-fun-buffers-that-are-special (buffers)
  "Return only those BUFFERS with shell like modes.
The mode list is defined in `gs-fun-special-modes'."
  (gs-fun-buffers-with-mode-in-list buffers gs-fun-special-modes))

(defun gs-fun-buffers-with-a-shell (buffers)
  "Return only those BUFFERS with shell like modes.
The mode list is defined in `gs-fun-shell-modes'."
  (gs-fun-buffers-with-mode-in-list buffers gs-fun-shell-modes))

(defun gs-fun-buffers-with-a-repl (buffers)
  "Return only those BUFFERS with shell like modes.
The mode list is defined in `gs-fun-repl-modes'."
  (gs-fun-buffers-with-mode-in-list buffers gs-fun-repl-modes))

(defun gs-fun-buffers-with-a-shell-or-repl (buffers)
  "Return only those BUFFERS with shell like modes.
The mode list is defined in `gs-fun-repl-modes'."
  (append (gs-fun-buffers-with-mode-in-list buffers gs-fun-repl-modes)
          (gs-fun-buffers-with-mode-in-list buffers gs-fun-shell-modes)))

(defun gs-fun-buffers-not-in-popper (buffers)
  "Return only those BUFFERS with eshell or shell.
MODE-LIST is a list of modes to compare against."
  (let ((popper-buffer-list (gs-fun-popper-buffers-from-source)))
    (cl-remove-if (lambda (b)
                    (cl-some (lambda (x)
                               (equal x b))
                             popper-buffer-list))
                  buffers)))

;; Buffer helper functions.
;;----------------------------------------------------------------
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

(defun gs-fun-get-buffer-names (buffers)
  "Return a list of the BUFFERS names."
  (mapcar #'buffer-name buffers))

;;------------------------------------------------------------------
;; Buffer rings.
;;------------------------------------------------------------------

;; These mirror the buffer-select-configs but as populated rings
;; of buffer names.

;; They need to be re-populated when the buffer-list
;; changes, or there is a persp-switch, persp-topic-create, or a
;; projectile switch.
;;
;;-------------------------------------------------------------------
;; Using Rings
;;-------------------------------------------------------------------

(defun gs-fun-auto-next-ring-buffer ()
  "Move to the next buffer in the ring.
Automatically choose the ring based on the `current-buffer'."
  (interactive)
  (gs-fun-next-ring-buffer
   (gs-fun-get-ring-for-current-buffer)))

(defun gs-fun-auto-previous-ring-buffer ()
  "Move to the previous buffer in the ring.
Automatically choose the ring based on the `current-buffer'."
  (interactive)
  (gs-fun-previous-ring-buffer
   (gs-fun-get-ring-for-current-buffer)))

(defun gs-fun-next-ring-buffer (ring-name)
  "Move to the next buffer in the buffer ring identified by RING-NAME.
Uses the name of the current buffer as the current location in the ring."
  (interactive)
  (gs-fun-switch-to-ring-buffer
   (ring-next (gs-fun-get-ring ring-name) (buffer-name)) ring-name))

(defun gs-fun-previous-ring-buffer (ring-name)
  "Move to the previous buffer in the buffer ring identified by RING-NAME."
  (interactive)
  (gs-fun-switch-to-ring-buffer
   (ring-previous (gs-fun-get-ring ring-name) (buffer-name)) ring-name))

;;-------------------------------------------------------------------
;; Ring creation.
;;-------------------------------------------------------------------

(defun gs-fun-make-buffer-ring (ring-config)
  "Make a cons of name and a ring made with items created with RING-CONFIG."
  (let* ((name (alist-get :name ring-config))
         (items (gs-fun-get-buffer-ring-items ring-config)))
    (cons name (gs-fun--make-a-ring items))))

(defun gs-fun--make-a-ring (items)
  "Make a ring of ITEMS."
  (let ((ring (make-ring (+ 1 (length items)))))
    (mapc (lambda (item)
            (ring-insert ring item))
          items)
    ring))

(defun gs-fun-make-buffer-rings ()
  "Create a list of buffer rings that can be cycled through.
Uses the configurations in buffer-ring-configurations to create
a list of rings with names.

This should be done after `buffer-list' changes, switching or creating
perspectives, projects or projectiles.
The rings will re-populate according to their source."
  (setq gs-fun-buffer-rings
        (mapcar #'gs-fun-make-buffer-ring
                gs-fun-buffer-select-configurations)))

(cl-defun gs-fun-get-buffer-ring-items (buffer-select-config)
  "Get the items for a buffer cycling ring from the new `buffer-list'.
Using the BUFFER-SELECT-CONFIG given, retrieve a list of buffer names."
  (grid-select-recent-list-order
   (gs-fun-buffer-names-with-config buffer-select-config) :buffer nil))

;;---------------------------------------
;; ring helpers.

(defun gs-fun-get-ring-for-current-buffer ()
  "Find the associated ring name for the current buffer."
  (gs-fun-lookup-buffer-config-name (gs-fun-get-current-buffer-type)))

(defun gs-fun-get-ring-foo ()
  (interactive)
  (message "get-ring %s type: %s" (gs-fun-get-ring-for-current-buffer)
           (gs-fun-lookup-buffer-config-name (gs-fun-get-current-buffer-type))))

(defun gs-fun-get-ring (name)
  "Return the ring with NAME."
  (cdr (assoc name gs-fun-buffer-rings)))

(defun gs-fun-popper-next-prev (buffer-name)
  "Bury all popper buffers and Toggle BUFFER-NAME.
This has the net effect of cycling through the popper buffers."
  (popper--bury-all)
  (popper-toggle buffer-name))

(defun gs-fun-get-ring-action (ring-name)
  "Get the action function for next and previous for a RING-NAME.
If the ring's configuration uses popper we use `gs-fun-popper-next-prev'.
If it is not popper we use switch to buffer."
  (if (alist-get :popper-source (gs-fun-get-buffer-config  ring-name))
      #'gs-fun-popper-next-prev
    #'switch-to-buffer))

(defun gs-fun-switch-to-ring-buffer (buffer ring-name)
  "Call the the proper function to switch to BUFFER.
Using RING-NAME ask for the proper function to use."
  (funcall (gs-fun-get-ring-action ring-name) buffer))



;; popper open, close and toggle.

(cl-defun gs-fun-get-a-buffer (buffer prompt
                                &key grid-select source popper-source
                                buffer-type
                                not-visible only-visible
                                no-popper not-current)
  "Get a buffer one way or another.
This is a prompt if all else fails.
If BUFFER is given, sweet! If not get a list of buffers according to the
criteria given. If there is only one, then that buffer will be used. If
more than one `completing-read' will use PROMPT unless GRID-SELECT is
true. For SOURCE, POPPER-SOURCE BUFFER-TYPE, NO-POPPER, NOT-VISIBLE
ONLY-VISIBLE AND NOT-CURRENT see the documentation for `gs-fun-buffers'."
  (let* ((buffer-list (when (not buffer)
                        (gs-fun-buffer-names :source source
                                       :popper-source popper-source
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

;;; Not used. think about deleting. FIXME

(defun gs-fun-popper-open (&optional buffer grid-select buffer-type)
  "Action function for loading a popper BUFFER when found.
Pop BUFFER given, if not given look in in the `buffer-list.'
If there is only one item, use it. If there is more prompt
with the list using `completing-read' or GRID-SELECT if true.
If BUFFER-TYPE is given the popper choices will be filtered
accorindingly."
  (interactive)
  (let* ((buffer (gs-fun-get-a-buffer buffer "Buffer to pop: "
                                :popper-source t
                                :buffer-type buffer-type
                                :not-current t
                                :not-visible t
                                :grid-select grid-select)))
    
    (when buffer
      (if (buffer-live-p (get-buffer buffer))
          (display-buffer buffer)
        (with-current-buffer buffer
          (run-hooks 'popper-open-popup-hook))))))

(defun gs-fun-popper-close (&optional buffer grid-select buffer-type)
  "Close a popper BUFFER if it is displayed.
If true GRID-SELECT will be used instead of `completing-read.'
Choices will be filter according to BUFFER-TYPE if given."
  (interactive)
  (let* ((buffer (gs-fun-get-a-buffer buffer "Buffer to pop: "
                                :popper-source t
                                :buffer-type buffer-type
                                :only-visible t
                                :grid-select grid-select))
         (window (get-buffer-window buffer)))
    
    (when window
      (popper--delete-popup (get-buffer-window buffer)))))

(defun gs-fun-popper-toggle (&optional buffer grid-select buffer-type)
  "Open or close a popper BUFFER.
If true GRID-SELECT will be used instead of `completing-read.'
Choices will be filter in accordance with BUFFER-TYPE."
  (interactive)
  (let* ((buffer (gs-fun-get-a-buffer buffer "Buffer to pop: "
                                :popper-source t
                                :buffer-type buffer-type
                                :only-visible t
                                :grid-select grid-select))
         (window (get-buffer-window buffer)))
    
    (if window
        (popper--delete-popup window)
      (gs-fun-popper-open buffer))))

;;-----------------------------------------------------------
;; Persp-topics and Rrepo together.
;;-----------------------------------------------------------

(require 'rrepo)
(require 'persp-topics)

;; if rrepo is installed create this nice function.
;; Assign it to p in Rrepos mode-maps.

(defun gs-fun-rrepo-persp-this (&optional install-id)
  "Open a perspective on the current rrepo installation record.
Searches the known `persp-topics' using the installation path.
If it finds a match it uses that topic. If there is no match
it creates a quick topic using the INSTALL-ID and path."
  (interactive)
  (let* ((install-id (rrepo-get-id install-id))
         (install-path (rrepo-installation-path install-id))
         (topic (persp-topics-find :dir install-path)))
    (if topic
        (persp-topics-goto topic)
      (persp-topics-quick-topic  install-id install-path))))

;; A grid select for topic-less repos.

(defun gs-fun-installed-rrepos-sans-topics ()
  "Returns a list of installed repo installs.
Only gives repos that don't have topics defined for their locations."
  
  (thread-last rrepo-installations
               (mapcar (lambda (repo)
                         (if (persp-topics-find :dir (cadddr repo))
                             nil repo)))
               (delete nil)))

(defun gs-fun-repo-quick-topic (repos name)
  "Open a Quick topic for an installed repo.
Given a list of Rrepo installed REPOS and a NAME create a
perspective a Quick topic on that directory with that name."
  (let ((repo
         (thread-last repos
                      (mapcar (lambda (repo) (when (equal (car repo) name) repo)))
                      (delete nil)
                      car)))
    (persp-topics-quick-topic name (cadddr repo))))

(defun gs-fun-repo-names (repos)
  "Give a list of repo install names that don't have topics.
Also omits any active perspectives of the same name.
REPOS should be a list of rrepo installation records."
  (persp-topics-inactive-or-all (mapcar #'car repos) nil))

(defun gs-fun-repo-select-and-go ()
  "Give a grid select of Rrepo installs that do not have topics.
When chosen, create a new perspective using a Quick topic.
Uses the name and directory of the install so only a template
choice is needed."
  (let* ((repos
          (gs-fun-installed-rrepos-sans-topics))
         (repo-names (gs-fun-repo-names repos))
         (action-fn (apply-partially
                     #'gs-fun-repo-quick-topic
                     repos)))
    
    (grid-select :items repo-names :action action-fn
                 :current-face persp-topics-ts-current-face
                 :grid-face persp-topics-ts-grid-face
                 :empty-face persp-topics-ts-empty-face)))



;;-----------------------------------------------------------
;;Consult sources, maybe preview someday.
;;-----------------------------------------------------------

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
;;            (add-hook 'after-change-functions
;;                      #'consult--tofu-hide-in-minibuffer nil 'local)
;;            (consult--setup-keymap keymap
;;                                   (consult--async-p table)
;;                                   narrow preview-key)
;;            (when initial-narrow (consult-narrow initial-narrow))
;;            (setq-local minibuffer-default-add-function
;;                        (apply-partially #'consult--add-history
;;                                         (consult--async-p table)
;;                                         add-history)
;;                        kill-transform-function #'consult--tofu-strip)))

;; I think grid-select should have a current-value changed hook,
;; and I could do something there. Whether I put the value in the
;; mini-buffer or trigger a function to do a preview directly,
;; I don't know.  Consult preview just hooks into the minibuffer
;; and grabs changes and values from there.
;;
;; what is here is a combination of
;; consult-buffer -> consult--multi -> consult--read-1 ->
;;                   consult--with-preview-f
;;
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
;;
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
;;
;;
;; (select (grid-select collection)))
;;
;; (When-let (history (plist-get (cdr selected) :history))
;;           (add-to-history history selected)))
;;
;; )

;;----------------------------------------------------------------
;; Other interactive functions.
;;----------------------------------------------------------------

;;----------------------------------------------------------------
;; Screenshots, screen capture. etc.  scr-capt-ot
;;----------------------------------------------------------------

;; These functions require external command line utilities be installed
;; on your system.
;;
;; - ffmpeg   - screen video capture.
;; - image-magick - screenshots
;; - scrot    - screenshots
;; - wmctrl   - to get active window list.
;;
;; Screenshots can be taken with image-magick or scrot.

(add-to-list 'display-buffer-alist
             (cons (rx-to-string gs-fun-screenshot-buffer)
                   (cons 'display-buffer-no-window
                         '((allow-no-window . t)))))

(add-to-list 'display-buffer-alist
             (cons (rx-to-string  gs-fun-ffmpeg-capture-buffer)
                   (cons 'display-buffer-no-window
                         '((allow-no-window . t)))))

(defun gs-fun-check-scrot-ffmpeg-execs ()
  "Check to ensure that executables are available.
These functions need ffmpeg, image-magick, scrot and wmctrl."
  (interactive)
  (if (not (and (executable-find "ffmpeg")
                (executable-find "import")
                (executable-find "scrot")
                (executable-find "wmctrl")))
      (message
       "GS-fun: Screenshots and screen capture need the following
executables: ffmpeg, image-magick/import, scrot, and wmctrl.")))

(defun gs-fun-scr-capt-ot ()
  "A grid select for screen capture and screenshots.
Uses ffmpeg, image-magick/import or scrot."
  (interactive)

  (let ((action-list
         (list ;;'("Stop!" . gs-fun-ffmpeg-capture-stop)
          '("Kill!" . gs-fun-ffmpeg-capture-kill)
          '("Scrot FS!" . gs-fun-lazy-fs)
          '("Capture!" . gs-fun-ffmpeg-capture)
          '("Scrot Select!" . gs-fun-lazy-select-window)
          (cons (format "shot Delay %s" gs-fun-screenshot-delay) #'gs-fun-set-screenshot-delay)
          (cons (format "capt Delay %s" gs-fun-screen-capture-delay) #'gs-fun-set-capture-delay)
          '("Dired shots" . gs-fun-dired-scrots)
          '("Dired capts" . gs-fun-dired-capts)
          '("Trim End" . gs-fun-ffmpeg-trim-end))))
    
    (grid-select :action-list action-list
                 :grid-face 'grid-select-grid-faceL
                 :current-face 'grid-select-current-faceL
                 :empty-face 'grid-select-empty-faceL)))

(defun gs-fun-dired-scrots ()
  "Dired on the default screenshot directory."
  (interactive)
  (dired gs-fun-screenshot-dir))

(defun gs-fun-dired-capts ()
  "Dired on the default screenshot directory."
  (interactive)
  (dired gs-fun-ffmpeg-capture-dir))

(defun gs-fun-lazy-fs ()
  "An even lazier fullscreen shot."
  (interactive)
  (gs-fun-lazy-scrot :screenshot-type :fullscreen))

(defun gs-fun-lazy-select-window ()
  "An even lazier `selected-window' shot."
  (interactive)
  (gs-fun-lazy-scrot :screenshot-type :select-window))

(defun gs-fun-set-capture-delay ()
  "A simple prompt to set the ffmpeg capture delay."
  (interactive)
  (setq gs-fun-screen-capture-delay
        (read-number "ffmpeg capture delay: "
                     gs-fun-screen-capture-delay)))

(defun gs-fun-set-screenshot-delay ()
  "A simple prompt to set the screenshot delay."
  (interactive)
  (setq gs-fun-screenshot-delay
        (read-number "Screenshot delay: "
                     gs-fun-screenshot-delay)))

;;-----------------------------------------------------------
;; FFmpeg to capture video.
;;-----------------------------------------------------------

(defun gs-fun-ffmpeg-capture (&optional filename delay)
  "Capture fullscreen video using ffmpeg.

FILENAME is the file to save to.
DELAY is how many seconds to wait before starting the capture.

This one works from a terminal but not as a process from Emacs.

ffmpeg -video_size 1920x1080 -framerate 25 -f x11grab -i :0.0+0,0 output.mp4

This is very weird. ffmpeg does not work if `start-process' or
`start-process-shell-command' start it. I've tried both. The resulting
video is not viewable.

This same ffmeg command works fine from the command line in a terminal.

Ican also call a shell command to start the process. that worked once and
never again. It is driving my cpu really really hard.

Be sure to set your screen size in `gs-fun-video-screen-size'."
  (interactive
   (list
    (read-file-name "File for screen capture: " gs-fun-ffmpeg-capture-dir)
    (read-number "Delay start in seconds: " gs-fun-screen-capture-delay)))
  
  (let* ((command-fmt "ffmpeg -video_size %s -framerate 25 -f x11grab -i :0.0+0,0 %s")
         (file-path (gs-fun-get-simple-filename filename gs-fun-default-video-extension))
         (file? (gs-fun-check-destination-file file-path))
         (command (format command-fmt gs-fun-video-screen-size file-path))
         (delay (or delay gs-fun-screen-capture-delay))
         (command (if (> 0 delay)
                      (format "sleep %s; %s" delay command)
                    command)))

    (if (executable-find "ffmpeg")
        (when (not file?)
          (progn
            (message "GS-fun: Starting ffmpeg screen capture: %s" command)
            (setq gs-fun-ffmpeg-capture-process
                  (start-process-shell-command "ffmpeg-capture"
                                               gs-fun-ffmpeg-capture-buffer
                                               command))))
      (message "GS-fun: The executable: ffmpeg is needed for this function."))))

(defun gs-fun-get-simple-filename (filename extension)
  "Insure there is a FILENAME with a good EXTENSION and path."
  (let* ((fname (or filename
                    (read-no-blanks-input
                     "Image/video simple file name: ")))
         (file-has-ext (file-name-extension fname))
         (file-has-dir (file-name-directory fname))
         (fname (if file-has-ext fname (concat fname extension))))
    (if file-has-dir fname (file-name-concat gs-fun-screenshot-dir fname))))

(defun gs-fun-check-destination-file (filename)
  "Check to see if the FILENAME exists and ask to delete it.
Returns if the file still exists. t or nil."
  (when (f-file? filename)
    (if (yes-or-no-p (format "%s file exists, delete it? " filename))
        (delete-file filename)
      (message "Move the file or choose another and try again.")))
  (f-file? filename))

(defun gs-fun-ffmpeg-capture-kill ()
  "The brute force method, Tell ffmpeg to quit.
This until `start-process' works."
  (interactive)
  (shell-command "killall ffmpeg"))

(defun gs-fun-ffmpeg-capture-stop ()
  "Tell ffmpeg to quit.
When `start-process' starts working."
  (interactive)
  (when gs-fun-ffmpeg-capture-process
    (message "GS-fun: Stopping ffmpeg screen capture: %s"
             gs-fun-ffmpeg-capture-process)
    
    (signal-process gs-fun-ffmpeg-capture-process 'STOP)
    (delete-process gs-fun-ffmpeg-capture-process)
    (setq gs-fun-ffmpeg-capture-process nil)))

(defun gs-fun-ffmpeg-trim-end (input-file output-file seconds)
  "Trim the end of the INPUT-FILE by SECONDS into the OUTPUT-FILE."
  (interactive
   (list
    (read-file-name "Input video: ")
    (read-file-name "Output video: ")
    (read-number "Number of seconds to trim: " 10)))
  
  (if (executable-find "ffmpeg")
      (let* ((input-file (or input-file
                             (read-file-name "Input video: ")))
             (output-file (or output-file
                              (read-file-name "Output video: ")))
             (seconds (or seconds
                          (read-number "Number of seconds to trim: "
                                       10)))
             (command (format "ffmpeg -sseof -%s -i %s -c copy %s"
                              seconds input-file output-file) ))
        (message "GS-fun: Trimming the end of a video: %s" command)
        (async-shell-command command))
    (message
     "GS-fun: The executable: ffmpeg is needed for this function.")))

;;---------------------------------------------------------------------
;; Image-magick for screenshots
;;---------------------------------------------------------------------

(defun gs-fun-image-magick-scrot (filename &optional screenshot-type delay)
  "Take a screenshot with image-magick.
FILENAME is the file to save to.
SCREENSHOT-TYPE is fullscreen, current-window or `select-window'.
Note that :current-window is not directly supported. Image-magick
can take window ID's or titles, but that is an extra step.

DELAY is how many seconds to wait before taking the screenshot.
For image-magick that is a sleep command just before the
call to import. The command is an sync-shell-command so
that means it will be sleeping there instead of in Emacs.

Everything except FILENAME has defaults it can fall back to.

Example CLI commands:
To get a selection...
import image.png

To get the whole screen.
import -window root image.png.

Capture an open window with its ID or title.
$ import -window \"Calculator\" image.png."

  (interactive
   (list
    (read-file-name "File for screen shot: " gs-fun-screenshot-dir)
    (completing-read "full-screen or window: " gs-fun-screenshot-types)
    (read-number "Delay shot in seconds: " gs-fun-screenshot-delay)))

  (if (executable-find "import")
      (let* ((command (gs-fun-format-image-magick-cmd
                       screenshot-type filename delay)))
        (message "GS-fun: Taking image-magick screenshot: %s" command)
        (async-shell-command command gs-fun-screenshot-buffer))))

(defun gs-fun-format-image-magick-cmd (screenshot-type filename delay)
  "Format the commandline for an image-magick screenshot.
Using the SCREENSHOT-TYPE, FILENAME, and DELAY."
  (let* ((screenshot-type (or screenshot-type gs-fun-default-screenshot-type))
         (delay (or delay gs-fun-screenshot-delay))
         ;; magick only knows window ids and titles.
         ;; select-window is the default.
         (window-title (when (equal screenshot-type :current-window)
                         (gs-fun-select-window-title)))
         
         (first-arg (cond
                     ((equal screenshot-type :fullscreen)
                      "-window root")
                     
                     ((equal screenshot-type :current-window)
                      (format "-window \"%s\"" window-title))
                     
                     (t "")))
         
         (command-fmt "import %s %s")
         (command-fmt (if (< 0 delay)
                          (format "sleep %s; %s" delay command-fmt)
                        command-fmt)))
    
    (format command-fmt first-arg filename)))

;;---------------------------------------------------------------------
;; Scrot for screenshots
;;---------------------------------------------------------------------

(defun gs-fun-scrot-scrot (filename &optional screenshot-type delay)
  "Take a screenshot with scrot.
FILENAME is the file to save to.
SCREENSHOT-TYPE is fullscreen, current-window or `select-window'.
DELAY is how many seconds to wait before taking the screenshot.

Everything except FILENAME has defaults it can fall back to.

Example CLI commands:
scrot -u   -- current window.
scrot -s   -- selection.
scrot -d 10  -- delay 10 seconds.
scrot image.jpg -- save to file."
  
  (interactive
   (list
    (read-file-name "File for screen shot:" gs-fun-screenshot-dir)
    (completing-read "full-screen or window" gs-fun-screenshot-types)
    (read-number "Delay for screenshot" gs-fun-screenshot-delay)))
  
  (if (executable-find "scrot")
      (let* ((command (gs-fun-format-scrot-cmd screenshot-type filename delay)))
        
        (message "GS-fun: Taking scrot screenshot: %s" command)
        (async-shell-command command gs-fun-screenshot-buffer))
    
    (message "GS-fun: The executable: scrot is needed for this function.")))

(defun gs-fun-format-scrot-cmd (screenshot-type filename delay)
  "Format the commandline for an image-magick screenshot.
Using the SCREENSHOT-TYPE, FILENAME, and DELAY."
  (let* ((screenshot-type (or screenshot-type gs-fun-default-screenshot-type))
         (delay (or delay gs-fun-screenshot-delay))
         
         (args (cond
                ((equal screenshot-type :full-screen) "")
                ((equal screenshot-type :current-window) "-u")
                ((equal screenshot-type :select-window) "-s")
                (t "")))
         
         (args (if (< 0 delay)
                   (format "%s -d %s" args delay)
                 args))
         
         (command-fmt "scrot %s %s"))
    
    (format command-fmt args filename)))

(cl-defun gs-fun-lazy-scrot (&key file func screenshot-type)
  "Take a screenshot without too many questions.

FILE can have an extension or not. If not it will take the one in
`gs-fun-default-image-extension'. The name will be prompted for if not
given,interactively or programatically.

FUNC is the function to use for screen shots.The function should
take a filename and type where type is one of the values in
`gs-fun-screenshot-types'. The gs-fun functions that do that are
`gs-fun-scrot-scrot'and gs-fun-magick-scrot. Either can be set as the default in
`gs-fun-default-screenshot-fn'.

SCREENSHOT-TYPE is one of the values from `gs-fun-screenshot-types'.
Note that gs-fun-magick-scrot does not support :current-window."
  (interactive
   (list
    (read-no-blanks-input "Image file name" "foo")))
  
  (let* (
         (file-path (gs-fun-get-simple-filename file gs-fun-default-image-extension))
         (func (or func gs-fun-default-screenshot-fn))
         (type (or screenshot-type gs-fun-default-screenshot-type)))

    (funcall func file-path type)))

;;---------------------------------------------------------------------
;; Active windows list.  Uses the shell command wmctrl.
;;---------------------------------------------------------------------

(defun gs-fun-window-cons (window-line)
  "Split a line from wmctrl and create a cons.
The cons will have the window ID and title. Argument WINDOW-LINE The
line identifying a window with it's ID and title."
  (let* ((split-line (split-string window-line " "))
         (id (car split-line))
         (title (string-join
                 (delete ""
                         (cddr (cddr split-line)))
                 " ")))
    
    (when (and (< 0 (length id))
               (< 0 (length title)))
      (cons id title))))


(defun gs-fun-active-windows ()
  "Use wmctrl -lx to create a list of window id's with their titles."
  (if (executable-find "wmctrl")
      (progn
        (with-current-buffer (get-buffer-create gs-fun-active-window-buffer))
        (shell-command "wmctrl -lx" gs-fun-active-window-buffer)

        (with-current-buffer "wmctrl-windows"
          (delete nil
                  (mapcar 'gs-fun-window-cons
                          (split-string (buffer-string) "\n")))))
    (message "GS-fun: The executable: wmctrl is needed for this function.")))

(defun gs-fun-active-window-titles ()
  "Return a list of active window titles."
  (mapcar #'cdr (gs-fun-active-windows)))

(defun gs-fun-select-window-title ()
  "Select a window title from the list of active windows."
  (completing-read "Select Window: " (gs-fun-active-window-titles)))

(provide 'gs-fun)
;;; gs-fun.el ends here.
