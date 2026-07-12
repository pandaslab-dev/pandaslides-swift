# PandaSlides

A native SwiftUI build of my original React slides app for building and running presentation slides on macOS.

## Why I built it

I built PandaSlides because I wanted a local, fast version of my slide operator app that felt more at home on a Mac. The project was also a way to learn SwiftUI by rebuilding something I already understood from the React version: service rundowns, lyric slides, design controls, and live output.

## Tech stack

- SwiftUI for the main interface
- AppKit for macOS windows and file panels
- Codable JSON for `.pandaslides` project files
- Xcode macOS app project with no external package dependencies

## Current features

- Create, open, and save `.pandaslides` projects (double-clickable from the Finder)
- Build a service rundown with sections and ordered slides, with drag reordering and thumbnails
- Edit a 1920 x 1080 slide canvas with text, lyric, scripture, image, shape, and lower-third layers
- Apply built-in templates for lyrics, scripture, sermons, welcomes, announcements, and closings
- Paste song lyrics and split them into slide sections
- Queue slides, send them live, move forward/back, blackout, and show a logo state — with bare-key shortcuts that never steal typing
- Open a display window (full screen on a second display) and a stage monitor
- Undo/redo with coalesced typing and drag gestures, and reopen recent projects

## What I learned

- How to manage SwiftUI state across nested project data, selected slides, queued slides, live slides, and selected canvas layers
- How to use `Codable` and a normalizer to keep a file format readable while still allowing the schema to evolve
- How to structure a desktop UI with a rundown, canvas, inspector, transport controls, and multiple output windows
- How to debug Xcode signing/build behavior while keeping the source repo clean for other people to run

Download at [slides.pandaslab.dev](https://slides.pandaslab.dev)

More docs:

- [Running the app](docs/RUNNING.md)
- [Using PandaSlides](docs/USAGE.md)
- [PandaSlides format and schema](docs/PANDASLIDES_FORMAT.md)
