# PandaSlides Format

PandaSlides projects use the `.pandaslides` extension. The file is pretty-printed JSON encoded with Swift `Codable`.

The current saved schema version is `2`.

## Top-level project

```json
{
  "id": "project-uuid",
  "name": "Sunday Service",
  "schemaVersion": 2,
  "kind": "service",
  "updatedAt": "2026-07-03T18:30:00Z",
  "serviceItems": []
}
```

Fields:

- `id`: stable project id string
- `name`: display name shown in the title bar and recent projects
- `schemaVersion`: currently `2`
- `kind`: one of `blank`, `service`, `event`, `songSet`, `demo`, or `custom`
- `updatedAt`: ISO 8601 date written on save
- `serviceItems`: ordered array of sections in the rundown

## Service items

A service item is one section of the rundown.

```json
{
  "id": "section-uuid",
  "title": "Worship",
  "type": "song",
  "orderIndex": 1,
  "subtitle": "Opening song",
  "slides": []
}
```

Fields:

- `id`: stable section id string
- `title`: section name
- `type`: one of `welcome`, `song`, `scripture`, `message`, `announcement`, `closing`, or `custom`
- `orderIndex`: section order in the rundown
- `subtitle`: optional secondary label
- `slides`: ordered array of slides inside the section

## Slides

```json
{
  "id": "slide-uuid",
  "title": "Chorus",
  "body": "We lift our eyes\nWe lift our song",
  "orderIndex": 0,
  "footer": null,
  "image": null,
  "audio": null,
  "design": {}
}
```

Fields:

- `id`: stable slide id string
- `title`: slide title in the rundown
- `body`: compatibility text summary for the slide
- `orderIndex`: slide order within its section
- `footer`: optional footer/reference text
- `image`: optional slide-level media
- `audio`: optional slide-level media
- `design`: full visual design used by the renderer

The visual output is driven by `design.elements`. The `body` field is kept as a simple summary so older files and list previews still have readable text.

## Media

Media is embedded directly in the project file as a data URL.

```json
{
  "dataUrl": "data:image/png;base64,...",
  "name": "background.png",
  "mimeType": "image/png"
}
```

This makes a `.pandaslides` file self-contained, but large images will also make the project file larger.

## Slide design

```json
{
  "canvasSize": { "width": 1920, "height": 1080 },
  "background": {},
  "elements": [],
  "themeId": "centerLyric",
  "safeAreaEnabled": true
}
```

Fields:

- `canvasSize`: design coordinate system. The app currently uses 1920 x 1080 by default.
- `background`: solid, gradient, image, or video background settings
- `elements`: ordered visual layers
- `themeId`: optional template id used by the inspector
- `safeAreaEnabled`: whether safe-area guides should be shown/used

## Colors

Colors are stored as RGBA channel values from `0` to `1`.

```json
{
  "red": 0.94,
  "green": 0.92,
  "blue": 0.88,
  "alpha": 1
}
```

## Backgrounds

Background kind is one of `solid`, `gradient`, `image`, or `video`.

Important fields:

- `kind`: active background type
- `solidColor`: color used for solid backgrounds
- `gradient`: optional `startColor`, `endColor`, and `direction`
- `image`: optional embedded image media
- `video`: optional video metadata
- `blurAmount`: blur applied to media backgrounds
- `dimAmount`: dark overlay amount for legibility

Gradient directions are `vertical`, `horizontal`, `diagonal`, and `radialHint`.

## Elements

Each slide element has a common layer envelope plus a payload for its type.

```json
{
  "id": "element-uuid",
  "name": "Lyric",
  "kind": "songLyricText",
  "frame": { "x": 220, "y": 340, "width": 1480, "height": 360 },
  "rotation": 0,
  "opacity": 1,
  "locked": false,
  "visible": true,
  "zIndex": 10,
  "text": {},
  "image": null,
  "shape": null,
  "lowerThird": null
}
```

Element kinds are `text`, `scriptureText`, `songLyricText`, `image`, `shape`, and `lowerThird`.

Coordinates in `frame` are in slide canvas units, not screen pixels. The renderer scales those values to fit the visible canvas or output window.

## Text payload

Text elements use:

- `text`
- `fontFamily`
- `fontSize`
- `weight`: `regular`, `medium`, `semibold`, `bold`, or `heavy`
- `textColor`
- `alignment`: `left`, `center`, or `right`
- `lineHeight`
- `characterSpacing`
- `uppercase`
- `shadow`
- `outline`
- `backgroundFill`
- `padding`

## Shape payload

Shape elements use:

- `kind`: `rectangle`, `capsule`, or `line`
- `fill`
- `stroke`
- `strokeWidth`
- `cornerRadius`

## Lower third payload

Lower thirds use:

- `title`
- `subtitle`
- `fill`
- `accent`

## Normalization

When a project is opened or saved, the app normalizes it:

- `schemaVersion` is raised to at least `2`
- service items and slides are reindexed by array order
- slides without design elements get a default template
- slide `body` is refreshed from the first visible text-like element
- legacy top-level `slides` files are imported into a single custom service item

That means array order is the source of truth, and `orderIndex` is repaired to match it.
