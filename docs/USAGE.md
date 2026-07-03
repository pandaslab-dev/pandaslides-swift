# Using PandaSlides

PandaSlides is built around an operator workflow: prepare a rundown, edit slides, queue the next slide, and send it live to an output window.

## Start a project

Use the start panel or the `File` menu to create a blank project, create a Sunday service template, open the demo project, or open an existing `.pandaslides` file.

Projects save as `.pandaslides` files. They are plain JSON, so they are easy to inspect, copy, or version.

## Build the rundown

The left sidebar is the rundown. A project contains sections like welcome, song, scripture, message, announcement, closing, or custom. Each section contains ordered slides.

From the rundown you can:

- Add a section
- Add, duplicate, delete, or reorder slides
- Rename sections inline
- Right-click a slide to send it live, duplicate it, or delete it
- Paste song lyrics and import them as a song section

Song import understands heading-style blocks such as `[Verse 1]`, `[Chorus]`, and `[Bridge]`, then turns each block into a slide.

## Edit slides

The center canvas shows the selected slide at a 16:9, 1920 x 1080 design size. The canvas can contain text, lyric text, scripture text, image layers, shapes, and lower thirds.

Useful editing actions:

- Add text, lyric, or image layers from the canvas toolbar
- Drag layers around the canvas
- Resize selected layers from the handle
- Double-click a text layer to edit directly on the canvas
- Use the inspector to set exact position, size, opacity, visibility, lock state, font, alignment, color, line height, tracking, uppercase, and shadow
- Use the layer list to select, duplicate, delete, and move layers forward or backward

The app includes templates for common slide types, including center lyric, lower lyric, scripture reading, sermon title, welcome, announcement, closing, minimal dark, warm amber, and image background lyric.

## Run a show

The transport bar at the bottom keeps the selected/queued slide separate from the live slide.

- `Queue Prev` and `Queue Next` move the queued slide without changing live output
- `Go Live` sends the queued slide to output
- `Previous` and `Next` move the live slide directly
- `Blackout` switches the output to black
- `Logo` switches the output to the logo state
- `Display` opens or closes the audience output window
- `Monitor` opens or closes the stage monitor window

Keyboard shortcuts are available from the app menus. Space or Return sends the queued slide live, arrow keys move through slides, `B` toggles blackout, and `L` toggles logo.
