# Using PandaSlides

PandaSlides is built around an operator workflow: prepare a rundown, edit slides, queue the next slide, and send it live to an output window.

## Start a project

On launch, the welcome panel offers a blank project, a Sunday service template, the demo project, an existing `.pandaslides` file, and your recent projects. The same actions live in the `File` menu, including `Open Recent`.

Projects save as `.pandaslides` files. They are plain JSON, so they are easy to inspect, copy, or version. Double-clicking a `.pandaslides` file in the Finder opens it in the app. If a project has unsaved changes, the app asks before replacing it or quitting.

The project name is edited directly in the window title bar. An "Edited" dot in the close button shows unsaved changes.

## Build the rundown

The sidebar is the rundown. A project contains sections like welcome, song, scripture, message, announcement, closing, or custom. Each section contains ordered slides with live thumbnails.

From the rundown you can:

- Add slides and sections, or import lyrics, from the `+` menu at the bottom of the sidebar (or the `Slide` menu)
- Rename sections inline in their headers
- Drag slides to reorder them within a section
- Right-click a slide to go live, queue it, duplicate, move, or delete it
- Right-click a section header to add a slide, duplicate, move, or delete the section

Song import understands heading-style blocks such as `[Verse 1]`, `[Chorus]`, and `Bridge:`, and blank lines split verses. Each block becomes a slide, and the sheet previews how many slides you will get.

## Edit slides

The center canvas shows the selected slide at a 16:9, 1920 x 1080 design size. Slides are built from layers: text, lyric text, scripture text, images, shapes, and lower thirds.

- Insert layers from the `+` toolbar button or the `Layer` menu
- Drag layers on the canvas; they snap to the canvas center with alignment guides
- Resize from any corner handle of the selection
- Double-click a text layer to edit it in place (Escape ends editing)
- Toggle the title-safe guides from the canvas header
- Use the inspector for exact position and size, opacity, visibility, lock state, font, size, weight, color, alignment, line height, tracking, uppercase, and shadow
- Use the Layers list to select, hide, lock, duplicate, delete, and rearrange layers
- Every edit is undoable; continuous edits like typing and dragging undo as one step

The app includes templates for common slide types, including center lyric, lower lyric, scripture reading, sermon title, welcome, announcement, closing, minimal dark, warm amber, and image background lyric. Apply them from the `Template` picker in the inspector.

## Run a show

The transport bar at the bottom keeps the queued slide separate from the live slide, with previews of both.

- `Queue` up/down move the queued slide without changing live output
- `Go Live` sends the queued slide to output
- The previous/next transport buttons move the live slide directly
- `Blackout` switches the output to black
- `Logo` switches the output to the holding screen
- `Display` opens the audience output window: full screen on a second display, or a floating 16:9 preview on a single-screen setup
- `Monitor` opens the stage monitor with current/next slides, section, slide count, and a clock

## Keyboard shortcuts

Live keys work whenever you are not typing in a text field, from both the main window and the stage monitor:

| Key | Action |
| --- | --- |
| Space or Return | Go live with the queued slide |
| Left / Right | Previous / next live slide |
| Up / Down | Queue previous / next |
| B | Toggle blackout |
| L | Toggle logo |
| Escape | Deselect the canvas layer |

Menu equivalents (⌘-based) cover the same actions plus slide, layer, and window management — see the `Slide`, `Layer`, `Transport`, and `Output` menus.
