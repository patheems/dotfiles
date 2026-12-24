#!/usr/bin/osascript

# Required parameters:
# @raycast.schemaVersion 1
# @raycast.title Finder Layout
# @raycast.mode silent

# Optional parameters:
# @raycast.icon 🗂️
# @raycast.packageName Window Layouts
# @raycast.description Five Finder windows: a 2x2 grid on the left two thirds, Downloads full height on the right.

use framework "AppKit"
use scripting additions

set homePath to POSIX path of (path to home folder)

# Folder per slot; the grid fills the left two columns, the last one takes the right column.
set gridFolders to {homePath, homePath, homePath & "Documents", homePath & "Projects"}
set sideFolder to homePath & "Downloads"

# Usable area of the screen that has focus (excludes menu bar and Dock).
# Cocoa measures from the bottom left, Finder bounds from the top left of the primary screen.
set primaryFrame to current application's NSScreen's screens()'s firstObject()'s frame()
set visibleFrame to current application's NSScreen's mainScreen()'s visibleFrame()
set primaryHeight to item 2 of item 2 of primaryFrame
set areaLeft to item 1 of item 1 of visibleFrame
set areaWidth to item 1 of item 2 of visibleFrame
set areaHeight to item 2 of item 2 of visibleFrame
set areaTop to primaryHeight - ((item 2 of item 1 of visibleFrame) + areaHeight)

set colWidth to areaWidth div 3
set rowHeight to areaHeight div 2

tell application "Finder"
	activate
	close every Finder window

	repeat with i from 1 to 4
		set col to (i - 1) mod 2
		set row to (i - 1) div 2
		set x to areaLeft + col * colWidth
		set y to areaTop + row * rowHeight
		my openWindow(item i of gridFolders, {x, y, x + colWidth, y + rowHeight})
	end repeat

	set x to areaLeft + 2 * colWidth
	my openWindow(sideFolder, {x, areaTop, areaLeft + areaWidth, areaTop + areaHeight})
end tell

on openWindow(folderPath, windowBounds)
	tell application "Finder"
		set w to make new Finder window to (POSIX file folderPath as alias)
		set current view of w to list view
		set bounds of w to windowBounds
	end tell
end openWindow
