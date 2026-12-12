---
name: Image File
prototype: builtin.layer.image
category: Media
layer: true
container: false
stateful: true
deviceFunction: false
component: false
variableType: false
keywords: [image, picture, photo, bitmap, png, jpeg, gif, animated image, remote image, url image, network image, placeholder, media layer, fill, fit, tile]
aliases: []
shortcut: null
libraryTags: ["mediaLayer"]
availableInComponentsOnly: false
---

## Short Description

Show a picture as a layer, from an imported file or a web URL.

## Pseudocode

```
imageFile(image, url, size, fillStyle, ...) -> layer(contents: urlImage ?? image), naturalSize, scale, loading  // url image, once downloaded, replaces image
```

## Description

Image File is a layer that shows an image, fitted into its Size by Fill Style (Fill, Fit, Stretch or Tile). The image comes from the Image input, or from a web address in URL. A downloaded image replaces Image, and Image serves as the placeholder until it arrives. The patch reports the image's natural size and pixel density, and whether a download is in progress.

## Ports

### Inputs

| Name          | Type               | typeInfo                               | Default               | Loop           | Category  | Description | Tag |
|---------------|--------------------|----------------------------------------|-----------------------|----------------|-----------|-------------|-----|
| Enable        | Boolean            | `BOOLEAN`                              | true                  | Loop the Patch |           | Whether the layer exists; when off it is removed from the hierarchy and layout | 1   |
| Position      | Point 3D           | `VEC3` subtype 1 (Point 3D)            | (0, 0, 0)             | Loop the Patch |           | Where the layer sits; Z sets depth | 2   |
| Position Type | Position Type      | `INTEGER` subtype 3 (Position Type)    | 0                     | Loop the Patch |           | 0 Relative, 1 Absolute. Relative lets the containing layer's layout place it; Absolute uses Anchor and Position | 30  |
| Size          | Size               | `DIMENSION_VEC2`                       | (300, 300)            | Loop the Patch |           | Layer width and height; an auto axis follows the image's natural size | 3   |
| Anchor        | Anchor             | `VEC2` subtype 5 (Anchor)              | (0, 0)                | Loop the Patch |           | Which point of the layer, and of its container, Position is measured from | 14  |
| URL           | Text               | `STRING`                               | `""`                  | Loop the Patch | Data      | Web address to download an image from; once loaded it replaces Image | 36  |
| Image         | Image              | `IMAGE`                                | Empty                 | Loop the Patch |           | Image to show; also the placeholder while URL loads or if it fails | 9   |
| Fill Style    | Enum               | `INTEGER` subtype 2 (Enum)             | 0                     | Loop the Patch |           | How the image fits the layer: 0 Fill, 1 Fit, 2 Stretch, 3 Tile | 26  |
| Opacity       | Progress           | `FLOAT` subtype 6 (Progress)           | 1                     | Loop the Patch |           | Layer transparency, clamped to 0–1 | 7   |
| Radius        | Corner Radius      | `VEC4` subtype 13 (Corner Radius)      | (0, auto, auto, auto) | Loop the Patch |           | Corner rounding per corner; auto corners copy the first | 24  |
| Smoothing     | Boolean            | `BOOLEAN`                              | false                 | Loop the Patch |           | Use smooth (continuous) corners instead of circular ones | 40  |
| Margin        | Edges              | `VEC4` subtype 12 (Edges)              | (0, 0, 0, 0)          | Loop the Patch | Layout    | Layout margin: space kept around the layer inside a layout container | 405 |
| Color         | Color              | `COLOR`                                | rgba(0, 0, 0, 1)      | Loop the Patch | Stroke    | Stroke color | 18  |
| Width         | Number             | `FLOAT` subtype 2 (Number)             | 0                     | Loop the Patch | Stroke    | Stroke width; 0 draws no stroke | 20  |
| Start         | Progress           | `FLOAT` subtype 6 (Progress)           | 0                     | Loop the Patch | Stroke    | Stroke start: where along the outline the stroke begins | 21  |
| End           | Progress           | `FLOAT` subtype 6 (Progress)           | 1                     | Loop the Patch | Stroke    | Stroke end: where along the outline the stroke stops | 22  |
| Line Cap      | Enum               | `INTEGER` subtype 2 (Enum)             | 0                     | Loop the Patch | Stroke    | Stroke line cap: 0 Butt, 1 Round, 2 Square | 27  |
| Line Join     | Enum               | `INTEGER` subtype 2 (Enum)             | 0                     | Loop the Patch | Stroke    | Stroke line join: 0 Miter, 1 Round, 2 Bevel | 34  |
| Position      | Enum               | `INTEGER` subtype 2 (Enum)             | 1                     | Loop the Patch | Stroke    | Stroke position relative to the edge: 0 Inside, 1 Center, 2 Outside | 29  |
| Color         | Color (solid only) | `COLOR` subtype 1 (Color (solid only)) | rgba(0, 0, 0, 1)      | Loop the Patch | Shadow    | Shadow color | 160 |
| Opacity       | Progress           | `FLOAT` subtype 6 (Progress)           | 0                     | Loop the Patch | Shadow    | Shadow opacity, clamped to 0–1; 0 draws no shadow | 161 |
| Radius        | Number             | `FLOAT`                                | 1                     | Loop the Patch | Shadow    | Shadow blur radius, never below 0 | 163 |
| Offset        | Position           | `VEC2` subtype 1 (Position)            | (0, 0)                | Loop the Patch | Shadow    | Shadow offset from the layer | 162 |
| Scale         | Point 3D           | `VEC3` subtype 6 (Point 3D)            | (1, auto, auto)       | Loop the Patch | Transform | Transform scale on X, Y, Z; auto axes copy X | 13  |
| Rotation      | Rotation 3D        | `VEC3` subtype 3 (Rotation 3D)         | (0, 0, 0)             | Loop the Patch | Transform | Transform rotation around X, Y and Z | 4   |
| Pivot         | Point 3D           | `VEC3` subtype 5 (Point 3D)            | (0.5, 0.5, 0)         | Loop the Patch | Transform | Transform origin for Rotation and Scale | 5   |
| Blend Mode    | Enum               | `INTEGER` subtype 2 (Enum)             | 0                     | Loop the Patch | Filters   | How the layer composites over what is behind it: 0 Normal, 1 Darken, 2 Multiply, 3 Color Burn, 4 Lighten, 5 Screen, 6 Color Dodge, 7 Overlay, 8 Soft Light, 9 Hard Light, 10 Difference, 11 Exclusion, 12 Hue, 13 Saturation, 14 Color, 15 Luminosity, 16 Plus Lighter, 17 Plus Darker | 38  |
| Effects       | Layer Effects      | `LAYER_EFFECTS`                        | Empty                 | Loop the Patch | Filters   | Filter effects applied to the layer's content | 39  |

### Outputs

| Name         | Type    | typeInfo         | Default | Category | Description | Tag  |
|--------------|---------|------------------|---------|----------|-------------|------|
|              | Image   | `IMAGE`          |         |          | Hidden: the image downloaded from URL, which the layer shows in place of Image | 37   |
| Natural Size |         | `VEC2` subtype 2 |         |          | Width and height of the image in points | 1004 |
| Scale        | Number  | `FLOAT`          |         |          | The image's pixel density, such as 2 for a @2x image | 1003 |
| Loading      | Boolean | `BOOLEAN`        |         |          | True while the URL image is downloading | 2001 |

## Port Notes

**URL and Image work as a pair.** The layer shows the URL image whenever one has loaded. Otherwise it shows Image. So Image is the placeholder while URL loads, and the fallback when URL is empty or the download fails.

**The first output is hidden.** It carries the downloaded image from the patch to its own layer and is not shown on the patch. Natural Size, Scale and Loading are the outputs a designer sees.

**Natural Size and Scale update when Image changes, when URL is cleared, or when a download finishes or fails.** A change of URL to a new address does not update them, and if it happens in the same frame as an Image change, the Image update is skipped. They describe whichever source last changed, not always the image on screen (see How It Works).

**Auto values.** Size can be auto on either axis. In Radius, auto corners copy the first corner; the fourth copies the third, which itself may be copying the first. In Scale, auto Y and Z copy X, so the default (1, auto, auto) is a uniform scale of 1.

**Position Type, Anchor and Margin depend on the parent.** Position Type only matters inside a layout container. Anywhere else the layer is always placed absolutely. Margin only applies to Relative layers inside a layout container; Absolute layers have their margins cleared.

**Stroke and Shadow only draw when visible.** The stroke is drawn only when Width is above 0.0001 and the stroke color's alpha is above 0.01. With the Butt cap, Start and End must also differ. The shadow is drawn only when its Opacity is above 0.

## How It Works

**Loading from a URL.** A download starts whenever URL changes to a non-empty address. If a download is already in progress it is cancelled first. Loading turns true when the download starts.

- **Success:** the downloaded image replaces Image on the layer. Natural Size and Scale take the downloaded image's values, and Loading turns false.
- **Failure:** the downloaded image is cleared, so the layer falls back to Image. Natural Size and Scale go back to Image's values, and Loading turns false.
- **While waiting:** the patch keeps checking every frame until the download finishes.

Each loop item keeps its own download.

**Changing to a new URL.** The image from the previous URL stays on screen until the new one finishes loading. It is replaced only on success. It is cleared only if the download fails or URL becomes empty.

**Clearing the URL.** Setting URL to an empty string clears the downloaded image and sets Loading false. The layer shows Image again, and Natural Size and Scale take Image's values.

**A download that returns no usable image.** If a download completes but yields no usable image, it is treated as finished, not failed. The layer shows Image, Natural Size becomes (0, 0) and Scale becomes 1, even if Image is set.

**Changing Image while a URL image is showing.** Natural Size and Scale switch to the new Image's values. The layer keeps showing the URL image, so the outputs no longer match what is on screen.

**No image at all.** When Image changes to something that is not an image, Natural Size becomes (0, 0) and Scale becomes 0. Scale is 0 here, not its starting value of 1.

**Scale for downloaded images.** A comment in the source says network images are always treated as 1x. As a result, a downloaded image's Natural Size is its pixel size.

**Fill Style (as traced in the Mac renderer):**
- **Fill** covers the layer and keeps the image's aspect ratio.
- **Fit** shows the whole image inside the layer, keeping the aspect ratio.
- **Stretch** distorts the image to the layer's exact size.
- **Tile** repeats the image across the layer at its natural point size.

Animated images play their animation on the layer, except with Fill Style Tile, which does not animate.

**Auto size.** If both Size axes are auto, the layer takes the shown image's natural size. If only one axis is auto, it follows the other axis to keep the image's aspect ratio. With Tile, the auto axis uses the image's natural length instead. With no image, or an image with a zero dimension, auto sizing has nothing to go on, and the specified size is used as is.

**Bounded values.** Opacity and Shadow Opacity are clamped to 0–1 when the layer reads them. Shadow Radius is held at 0 or more.

**Loops.** Each loop index produces its own copy of the layer, with its own Image, URL, download and outputs. A shorter input loop repeats from the start to fill the longest one. Enable is checked per loop item, so individual copies can be turned off.

**Enable off** removes that copy from the layer hierarchy entirely, so it takes no space in a layout. It is not just hidden.

## Examples

- **Photo card** - Show a product photo with Fill Style Fill and rounded corners via Radius
- **Remote avatar** - Feed a profile picture URL from JSON into URL, with a grey silhouette in Image as the placeholder
- **Loading spinner** - Drive a spinner's Enable from Loading so it shows only while the URL image downloads
- **Aspect-correct sizing** - Set Size width to a fixed value and height to auto so the layer keeps the image's proportions
- **Photo grid** - Feed a loop of URLs into URL to get one image layer per item, each loading independently
- **Patterned background** - Use a small texture with Fill Style Tile to repeat it across a large layer
- **Layout from image size** - Read Natural Size to size or position other layers to match the image

## Notes

- **Three library entries.** The editor registers this one patch three times:
  - **Image File** opens a file picker.
  - **Live Image** opens a file picker and links the picked file as a live resource.
  - **Image Layer** inserts the layer with no image.

  When inserted from a picked file, the layer is named after the file, gets the image in Image, and its Size is set to the image's point size with aspect ratio locked.
- **Z Index.** When the Z Index preference is enabled, a Z Index input appears after Position Type.
- **Older files.** Image layers saved with the prototype `builtin.image` are migrated to this patch when the file loads.
- **Related patches.** To bring an image into the graph as a value rather than a layer, use Image. For a general HTTP request with more control over method, headers and body, use Network Request. Video File is the equivalent layer for video.

## JavaScript

```javascript
// One Image File layer item. URL downloads replace the static image once loaded.
class ImageFileLayer {
  constructor() {
    this.urlImage = null;     // hidden output: downloaded image
    this.naturalSize = [0, 0];
    this.scale = 1;
    this.loading = false;
    this.request = null;
  }

  onUrlChanged(url, image) {
    if (url) {
      this.request?.abort();
      this.request = new AbortController();
      this.loading = true;
      fetchImage(url, this.request.signal)
        .then((img) => {
          this.urlImage = img;                       // may be null if unusable
          this.naturalSize = img ? [img.width, img.height] : [0, 0];
          this.scale = 1;                            // 1x for downloads, and 1 when unusable
          this.loading = false;
        })
        .catch((err) => {
          if (err.name === "AbortError") return;     // superseded request: ignore
          this.urlImage = null;                      // fall back to static image
          this.loading = false;
          this.measure(image);
        });
      // previous urlImage stays visible until the new one arrives
    } else {
      this.urlImage = null;
      this.loading = false;
      this.measure(image);
    }
  }

  onImageChanged(image) { this.measure(image); }   // even if urlImage is showing

  measure(image) {
    this.naturalSize = image ? [image.width, image.height] : [0, 0];
    this.scale = image ? image.scale : 0;
  }

  contents(image) { return this.urlImage ?? image; }
}

// Fill Style → CSS object-fit
const fillStyle = ["cover", "contain", "fill", /* Tile */ "repeat"];
```

## Swift

```swift
import SwiftUI

// Image File ≈ AsyncImage with a placeholder, a content mode and layer styling.
struct ImageFileLayer: View {
    var url: URL?
    var placeholder: Image          // the Image input
    var size: CGSize
    var fill: ContentMode = .fill   // Fill → .fill, Fit → .fit
    var cornerRadius: CGFloat = 0
    var smoothing = false           // Smoothing: continuous vs circular corners
    var opacity: Double = 1

    var body: some View {
        AsyncImage(url: url) { phase in
            switch phase {
            case .success(let image):
                image.resizable().aspectRatio(contentMode: fill)
            default:                // loading, failed, or no URL: show placeholder
                // (unlike Image File, AsyncImage returns here when url changes;
                //  Image File keeps the previous URL image until the new one loads)
                placeholder.resizable().aspectRatio(contentMode: fill)
            }
        }
        .frame(width: size.width, height: size.height)
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: smoothing ? .continuous : .circular))
        .opacity(min(max(opacity, 0), 1))
    }
}
// Stretch ≈ .resizable() without aspectRatio; Tile ≈ .resizable(resizingMode: .tile)
```

## Sample

```json
{
  "identifier": 6035860859718883339,
  "builtin": "IMAGE_LAYER",
  "prototype": "builtin.layer.image",
  "layerHierarchy": {
    "identifier": 0
  },
  "name": "Image File",
  "inputs": [
    {
      "identifier": 0,
      "tag": 1,
      "name": "Enable",
      "typeInfo": {"type": "BOOLEAN", "subtype": 0},
      "defaultValue": {"type": "BOOLEAN", "boolVal": true},
      "editorData": {"type": "MAP", "mapVal": []},
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 2,
      "name": "Position",
      "typeInfo": {"type": "VEC3", "subtype": 1},
      "defaultValue": {"type": "VEC3", "float3Val": {"x": 0.0, "y": 0.0, "z": 0.0}},
      "editorData": {"type": "MAP", "mapVal": []},
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 30,
      "name": "Position Type",
      "typeInfo": {"type": "INTEGER", "subtype": 3},
      "defaultValue": {"type": "INTEGER", "intVal": 0},
      "editorData": {
        "type": "MAP",
        "mapVal": [
          {"key": "enumOptions", "value": {"type": "ARRAY", "arrayVal": {"value": [
            {"type": "STRING", "strVal": "Relative"},
            {"type": "STRING", "strVal": "Absolute"}
          ]}}},
          {"key": "hiddenName", "value": {"type": "BOOLEAN", "boolVal": true}}
        ]
      },
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 3,
      "name": "Size",
      "typeInfo": {"type": "DIMENSION_VEC2", "subtype": 0},
      "defaultValue": {
        "type": "DIMENSION_VEC2",
        "dimensionVec2Val": {
          "x": {"type": "FIXED", "value": 300.0},
          "y": {"type": "FIXED", "value": 300.0}
        }
      },
      "editorData": {"type": "MAP", "mapVal": []},
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 14,
      "name": "Anchor",
      "typeInfo": {"type": "VEC2", "subtype": 5},
      "defaultValue": {"type": "VEC2", "float2Val": {"x": 0.0, "y": 0.0}},
      "editorData": {"type": "MAP", "mapVal": []},
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 36,
      "name": "URL",
      "typeInfo": {"type": "STRING", "subtype": 0},
      "defaultValue": {"type": "STRING", "strVal": ""},
      "editorData": {
        "type": "MAP",
        "mapVal": [
          {"key": "category", "value": {"type": "STRING", "strVal": "Data"}}
        ]
      },
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 9,
      "name": "Image",
      "typeInfo": {"type": "IMAGE", "subtype": 0},
      "defaultValue": {"type": "IMAGE", "intVal": 0},
      "editorData": {"type": "MAP", "mapVal": []},
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 26,
      "name": "Fill Style",
      "typeInfo": {"type": "INTEGER", "subtype": 2},
      "defaultValue": {"type": "INTEGER", "intVal": 0},
      "editorData": {
        "type": "MAP",
        "mapVal": [
          {"key": "enumOptions", "value": {"type": "ARRAY", "arrayVal": {"value": [
            {"type": "STRING", "strVal": "Fill"},
            {"type": "STRING", "strVal": "Fit"},
            {"type": "STRING", "strVal": "Stretch"},
            {"type": "STRING", "strVal": "Tile"}
          ]}}}
        ]
      },
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 7,
      "name": "Opacity",
      "typeInfo": {
        "type": "FLOAT",
        "subtype": 6,
        "minimumValue": {"type": "FLOAT", "floatVal": 0.0},
        "maximumValue": {"type": "FLOAT", "floatVal": 1.0}
      },
      "defaultValue": {"type": "FLOAT", "floatVal": 1.0},
      "editorData": {"type": "MAP", "mapVal": []},
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 24,
      "name": "Radius",
      "typeInfo": {
        "type": "VEC4",
        "subtype": 13,
        "autoSentinelValue": {"type": "INTEGER", "intVal": -10000},
        "dependencyVector": [0, 0, 0, 2]
      },
      "defaultValue": {"type": "VEC4", "float4Val": {"x": 0.0, "y": -10000.0, "z": -10000.0, "w": -10000.0}},
      "editorData": {"type": "MAP", "mapVal": []},
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 40,
      "name": "Smoothing",
      "typeInfo": {"type": "BOOLEAN", "subtype": 0},
      "defaultValue": {"type": "BOOLEAN", "boolVal": false},
      "editorData": {"type": "MAP", "mapVal": []},
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 405,
      "name": "Margin",
      "typeInfo": {"type": "VEC4", "subtype": 12},
      "defaultValue": {"type": "VEC4", "float4Val": {"x": 0.0, "y": 0.0, "z": 0.0, "w": 0.0}},
      "editorData": {
        "type": "MAP",
        "mapVal": [
          {"key": "category", "value": {"type": "STRING", "strVal": "Layout"}}
        ]
      },
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 18,
      "name": "Color",
      "typeInfo": {"type": "COLOR", "subtype": 0},
      "defaultValue": {
        "type": "COLOR",
        "gradientColorVal": {
          "gradientStops": [
            {"position": 0.0, "color": {"x": 0.0, "y": 0.0, "z": 0.0, "w": 1.0}}
          ],
          "type": "NONE",
          "startPosition": {"x": 0.0, "y": 0.0},
          "endPosition": {"x": 1.0, "y": 1.0},
          "ratio": 1
        }
      },
      "editorData": {
        "type": "MAP",
        "mapVal": [
          {"key": "category", "value": {"type": "STRING", "strVal": "Stroke"}}
        ]
      },
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 20,
      "name": "Width",
      "typeInfo": {"type": "FLOAT", "subtype": 2},
      "defaultValue": {"type": "FLOAT", "floatVal": 0.0},
      "editorData": {
        "type": "MAP",
        "mapVal": [
          {"key": "category", "value": {"type": "STRING", "strVal": "Stroke"}}
        ]
      },
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 21,
      "name": "Start",
      "typeInfo": {"type": "FLOAT", "subtype": 6},
      "defaultValue": {"type": "FLOAT", "floatVal": 0.0},
      "editorData": {
        "type": "MAP",
        "mapVal": [
          {"key": "category", "value": {"type": "STRING", "strVal": "Stroke"}}
        ]
      },
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 22,
      "name": "End",
      "typeInfo": {"type": "FLOAT", "subtype": 6},
      "defaultValue": {"type": "FLOAT", "floatVal": 1.0},
      "editorData": {
        "type": "MAP",
        "mapVal": [
          {"key": "category", "value": {"type": "STRING", "strVal": "Stroke"}}
        ]
      },
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 27,
      "name": "Line Cap",
      "typeInfo": {"type": "INTEGER", "subtype": 2},
      "defaultValue": {"type": "INTEGER", "intVal": 0},
      "editorData": {
        "type": "MAP",
        "mapVal": [
          {"key": "category", "value": {"type": "STRING", "strVal": "Stroke"}},
          {"key": "enumOptions", "value": {"type": "ARRAY", "arrayVal": {"value": [
            {"type": "STRING", "strVal": "Butt"},
            {"type": "STRING", "strVal": "Round"},
            {"type": "STRING", "strVal": "Square"}
          ]}}}
        ]
      },
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 34,
      "name": "Line Join",
      "typeInfo": {"type": "INTEGER", "subtype": 2},
      "defaultValue": {"type": "INTEGER", "intVal": 0},
      "editorData": {
        "type": "MAP",
        "mapVal": [
          {"key": "category", "value": {"type": "STRING", "strVal": "Stroke"}},
          {"key": "enumOptions", "value": {"type": "ARRAY", "arrayVal": {"value": [
            {"type": "STRING", "strVal": "Miter"},
            {"type": "STRING", "strVal": "Round"},
            {"type": "STRING", "strVal": "Bevel"}
          ]}}}
        ]
      },
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 29,
      "name": "Position",
      "typeInfo": {"type": "INTEGER", "subtype": 2},
      "defaultValue": {"type": "INTEGER", "intVal": 1},
      "editorData": {
        "type": "MAP",
        "mapVal": [
          {"key": "category", "value": {"type": "STRING", "strVal": "Stroke"}},
          {"key": "enumOptions", "value": {"type": "ARRAY", "arrayVal": {"value": [
            {"type": "STRING", "strVal": "Inside"},
            {"type": "STRING", "strVal": "Center"},
            {"type": "STRING", "strVal": "Outside"}
          ]}}}
        ]
      },
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 160,
      "name": "Color",
      "typeInfo": {"type": "COLOR", "subtype": 1},
      "defaultValue": {
        "type": "COLOR",
        "gradientColorVal": {
          "gradientStops": [
            {"position": 0.0, "color": {"x": 0.0, "y": 0.0, "z": 0.0, "w": 1.0}}
          ],
          "type": "NONE",
          "startPosition": {"x": 0.0, "y": 0.0},
          "endPosition": {"x": 1.0, "y": 1.0},
          "ratio": 1
        }
      },
      "editorData": {
        "type": "MAP",
        "mapVal": [
          {"key": "category", "value": {"type": "STRING", "strVal": "Shadow"}}
        ]
      },
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 161,
      "name": "Opacity",
      "typeInfo": {
        "type": "FLOAT",
        "subtype": 6,
        "minimumValue": {"type": "FLOAT", "floatVal": 0.0},
        "maximumValue": {"type": "FLOAT", "floatVal": 1.0}
      },
      "defaultValue": {"type": "INTEGER", "intVal": 0},
      "editorData": {
        "type": "MAP",
        "mapVal": [
          {"key": "category", "value": {"type": "STRING", "strVal": "Shadow"}}
        ]
      },
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 163,
      "name": "Radius",
      "typeInfo": {
        "type": "FLOAT",
        "subtype": 0,
        "minimumValue": {"type": "INTEGER", "intVal": 0}
      },
      "defaultValue": {"type": "INTEGER", "intVal": 1},
      "editorData": {
        "type": "MAP",
        "mapVal": [
          {"key": "category", "value": {"type": "STRING", "strVal": "Shadow"}}
        ]
      },
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 162,
      "name": "Offset",
      "typeInfo": {"type": "VEC2", "subtype": 1},
      "defaultValue": {"type": "VEC2", "float2Val": {"x": 0.0, "y": 0.0}},
      "editorData": {
        "type": "MAP",
        "mapVal": [
          {"key": "category", "value": {"type": "STRING", "strVal": "Shadow"}}
        ]
      },
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 13,
      "name": "Scale",
      "typeInfo": {
        "type": "VEC3",
        "subtype": 6,
        "autoSentinelValue": {"type": "INTEGER", "intVal": -10000},
        "dependencyVector": [0, 0, 0]
      },
      "defaultValue": {"type": "VEC3", "float3Val": {"x": 1.0, "y": -10000.0, "z": -10000.0}},
      "editorData": {
        "type": "MAP",
        "mapVal": [
          {"key": "category", "value": {"type": "STRING", "strVal": "Transform"}}
        ]
      },
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 4,
      "name": "Rotation",
      "typeInfo": {"type": "VEC3", "subtype": 3},
      "defaultValue": {"type": "VEC3", "float3Val": {"x": 0.0, "y": 0.0, "z": 0.0}},
      "editorData": {
        "type": "MAP",
        "mapVal": [
          {"key": "category", "value": {"type": "STRING", "strVal": "Transform"}}
        ]
      },
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 5,
      "name": "Pivot",
      "typeInfo": {"type": "VEC3", "subtype": 5},
      "defaultValue": {"type": "VEC3", "float3Val": {"x": 0.5, "y": 0.5, "z": 0.0}},
      "editorData": {
        "type": "MAP",
        "mapVal": [
          {"key": "category", "value": {"type": "STRING", "strVal": "Transform"}}
        ]
      },
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 38,
      "name": "Blend Mode",
      "typeInfo": {"type": "INTEGER", "subtype": 2},
      "defaultValue": {"type": "INTEGER", "intVal": 0},
      "editorData": {
        "type": "MAP",
        "mapVal": [
          {"key": "category", "value": {"type": "STRING", "strVal": "Filters"}},
          {"key": "enumOptions", "value": {"type": "ARRAY", "arrayVal": {"value": [
            {"type": "STRING", "strVal": "Normal"},
            {"type": "STRING", "strVal": "Darken"},
            {"type": "STRING", "strVal": "Multiply"},
            {"type": "STRING", "strVal": "Color Burn"},
            {"type": "STRING", "strVal": "Lighten"},
            {"type": "STRING", "strVal": "Screen"},
            {"type": "STRING", "strVal": "Color Dodge"},
            {"type": "STRING", "strVal": "Overlay"},
            {"type": "STRING", "strVal": "Soft Light"},
            {"type": "STRING", "strVal": "Hard Light"},
            {"type": "STRING", "strVal": "Difference"},
            {"type": "STRING", "strVal": "Exclusion"},
            {"type": "STRING", "strVal": "Hue"},
            {"type": "STRING", "strVal": "Saturation"},
            {"type": "STRING", "strVal": "Color"},
            {"type": "STRING", "strVal": "Luminosity"},
            {"type": "STRING", "strVal": "Plus Lighter"},
            {"type": "STRING", "strVal": "Plus Darker"}
          ]}}}
        ]
      },
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 39,
      "name": "Effects",
      "typeInfo": {"type": "LAYER_EFFECTS", "subtype": 0},
      "defaultValue": {"type": "LAYER_EFFECTS", "layerEffectsVal": {}},
      "editorData": {
        "type": "MAP",
        "mapVal": [
          {"key": "category", "value": {"type": "STRING", "strVal": "Filters"}}
        ]
      },
      "loopBehavior": "Default",
      "virtualPortID": 0
    }
  ],
  "outputs": [
    {
      "identifier": 0,
      "tag": 37,
      "typeInfo": {"type": "IMAGE", "subtype": 0},
      "defaultValue": {"type": "IMAGE", "intVal": 0},
      "editorData": {
        "type": "MAP",
        "mapVal": [
          {"key": "hidden", "value": {"type": "BOOLEAN", "boolVal": true}}
        ]
      },
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 1004,
      "name": "Natural Size",
      "typeInfo": {"type": "VEC2", "subtype": 2},
      "defaultValue": {"type": "VEC2", "float2Val": {"x": 0.0, "y": 0.0}},
      "editorData": {"type": "MAP", "mapVal": []},
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 1003,
      "name": "Scale",
      "typeInfo": {"type": "FLOAT", "subtype": 0},
      "defaultValue": {"type": "FLOAT", "floatVal": 1.0},
      "editorData": {"type": "MAP", "mapVal": []},
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 2001,
      "name": "Loading",
      "typeInfo": {"type": "BOOLEAN", "subtype": 0},
      "defaultValue": {"type": "BOOLEAN", "boolVal": false},
      "editorData": {"type": "MAP", "mapVal": []},
      "loopBehavior": "Default",
      "virtualPortID": 0
    }
  ],
  "editorData": {
    "type": "MAP",
    "mapVal": [
      {
        "key": "libraryInfo",
        "value": {
          "type": "MAP",
          "mapVal": [
            {"key": "category", "value": {"type": "STRING", "strVal": "Media"}},
            {"key": "tags", "value": {"type": "ARRAY", "arrayVal": {"value": [
              {"type": "STRING", "strVal": "mediaLayer"}
            ]}}}
          ]
        }
      }
    ]
  },
  "kind": "BUILTIN_INSTANCE",
  "componentReference": {
    "mainUUID": {},
    "sourceUUID": {},
    "versionUUID": {}
  }
}
```

## Schema

```json
{
  "$schema": "https://json-schema.org/draft/2020-12/schema",
  "title": "builtin.layer.image instance",
  "allOf": [
    {
      "$ref": "#/$defs/diamond_engine_PatchF"
    }
  ],
  "type": "object",
  "required": [
    "identifier",
    "builtin",
    "prototype",
    "name",
    "kind",
    "layerHierarchy",
    "editorData",
    "componentReference",
    "inputs",
    "outputs"
  ],
  "properties": {
    "identifier": {
      "type": "integer"
    },
    "builtin": {
      "const": "IMAGE_LAYER"
    },
    "prototype": {
      "const": "builtin.layer.image"
    },
    "name": {
      "type": "string",
      "default": "Image File"
    },
    "kind": {
      "const": "BUILTIN_INSTANCE"
    },
    "layerHierarchy": {
      "type": "object",
      "required": [],
      "properties": {
        "identifier": {
          "const": 0
        },
        "layerIndex": {
          "const": 0
        }
      },
      "additionalProperties": false
    },
    "editorData": {
      "default": {
        "type": "MAP",
        "mapVal": [
          {
            "key": "libraryInfo",
            "value": {
              "type": "MAP",
              "mapVal": [
                {
                  "key": "category",
                  "value": {
                    "type": "STRING",
                    "strVal": "Media"
                  }
                },
                {
                  "key": "tags",
                  "value": {
                    "type": "ARRAY",
                    "arrayVal": {
                      "value": [
                        {
                          "type": "STRING",
                          "strVal": "mediaLayer"
                        }
                      ]
                    }
                  }
                }
              ]
            }
          }
        ]
      }
    },
    "componentReference": {
      "type": "object",
      "required": [
        "mainUUID",
        "sourceUUID",
        "versionUUID"
      ],
      "properties": {
        "mainUUID": {
          "type": "object",
          "required": [],
          "properties": {},
          "additionalProperties": false
        },
        "sourceUUID": {
          "type": "object",
          "required": [],
          "properties": {},
          "additionalProperties": false
        },
        "versionUUID": {
          "type": "object",
          "required": [],
          "properties": {},
          "additionalProperties": false
        }
      },
      "additionalProperties": false
    },
    "inputs": {
      "type": "array",
      "prefixItems": [
        {
          "type": "object",
          "required": [
            "name",
            "typeInfo",
            "tag"
          ],
          "properties": {
            "name": {
              "const": "Enable",
              "description": "Whether the layer exists; when off it is removed from the hierarchy and layout"
            },
            "typeInfo": {
              "type": "object",
              "required": [
                "type"
              ],
              "properties": {
                "type": {
                  "const": "BOOLEAN"
                },
                "subtype": {
                  "const": 0
                }
              }
            },
            "tag": {
              "const": 1
            }
          }
        },
        {
          "type": "object",
          "required": [
            "name",
            "typeInfo",
            "tag"
          ],
          "properties": {
            "name": {
              "const": "Position",
              "description": "Where the layer sits; Z sets depth"
            },
            "typeInfo": {
              "type": "object",
              "required": [
                "type",
                "subtype"
              ],
              "properties": {
                "type": {
                  "const": "VEC3"
                },
                "subtype": {
                  "const": 1
                }
              }
            },
            "tag": {
              "const": 2
            }
          }
        },
        {
          "type": "object",
          "required": [
            "name",
            "typeInfo",
            "tag"
          ],
          "properties": {
            "name": {
              "const": "Position Type",
              "description": "0 Relative, 1 Absolute. Relative lets the containing layer's layout place it; Absolute uses Anchor and Position"
            },
            "typeInfo": {
              "type": "object",
              "required": [
                "type",
                "subtype"
              ],
              "properties": {
                "type": {
                  "const": "INTEGER"
                },
                "subtype": {
                  "const": 3
                }
              }
            },
            "tag": {
              "const": 30
            }
          }
        },
        {
          "type": "object",
          "required": [
            "name",
            "typeInfo",
            "tag"
          ],
          "properties": {
            "name": {
              "const": "Size",
              "description": "Layer width and height; an auto axis follows the image's natural size"
            },
            "typeInfo": {
              "type": "object",
              "required": [
                "type"
              ],
              "properties": {
                "type": {
                  "const": "DIMENSION_VEC2"
                },
                "subtype": {
                  "const": 0
                }
              }
            },
            "tag": {
              "const": 3
            }
          }
        },
        {
          "type": "object",
          "required": [
            "name",
            "typeInfo",
            "tag"
          ],
          "properties": {
            "name": {
              "const": "Anchor",
              "description": "Which point of the layer, and of its container, Position is measured from"
            },
            "typeInfo": {
              "type": "object",
              "required": [
                "type",
                "subtype"
              ],
              "properties": {
                "type": {
                  "const": "VEC2"
                },
                "subtype": {
                  "const": 5
                }
              }
            },
            "tag": {
              "const": 14
            }
          }
        },
        {
          "type": "object",
          "required": [
            "name",
            "typeInfo",
            "tag"
          ],
          "properties": {
            "name": {
              "const": "URL",
              "description": "Web address to download an image from; once loaded it replaces Image"
            },
            "typeInfo": {
              "type": "object",
              "required": [
                "type"
              ],
              "properties": {
                "type": {
                  "const": "STRING"
                },
                "subtype": {
                  "const": 0
                }
              }
            },
            "tag": {
              "const": 36
            }
          }
        },
        {
          "type": "object",
          "required": [
            "name",
            "typeInfo",
            "tag"
          ],
          "properties": {
            "name": {
              "const": "Image",
              "description": "Image to show; also the placeholder while URL loads or if it fails"
            },
            "typeInfo": {
              "type": "object",
              "required": [
                "type"
              ],
              "properties": {
                "type": {
                  "const": "IMAGE"
                },
                "subtype": {
                  "const": 0
                }
              }
            },
            "tag": {
              "const": 9
            }
          }
        },
        {
          "type": "object",
          "required": [
            "name",
            "typeInfo",
            "tag"
          ],
          "properties": {
            "name": {
              "const": "Fill Style",
              "description": "How the image fits the layer: 0 Fill, 1 Fit, 2 Stretch, 3 Tile"
            },
            "typeInfo": {
              "type": "object",
              "required": [
                "type",
                "subtype"
              ],
              "properties": {
                "type": {
                  "const": "INTEGER"
                },
                "subtype": {
                  "const": 2
                }
              }
            },
            "tag": {
              "const": 26
            }
          }
        },
        {
          "type": "object",
          "required": [
            "name",
            "typeInfo",
            "tag"
          ],
          "properties": {
            "name": {
              "const": "Opacity",
              "description": "Layer transparency, clamped to 0\u20131"
            },
            "typeInfo": {
              "type": "object",
              "required": [
                "subtype"
              ],
              "properties": {
                "type": {
                  "const": "FLOAT"
                },
                "subtype": {
                  "const": 6
                }
              }
            },
            "tag": {
              "const": 7
            }
          }
        },
        {
          "type": "object",
          "required": [
            "name",
            "typeInfo",
            "tag"
          ],
          "properties": {
            "name": {
              "const": "Radius",
              "description": "Corner rounding per corner; auto corners copy the first"
            },
            "typeInfo": {
              "type": "object",
              "required": [
                "type",
                "subtype"
              ],
              "properties": {
                "type": {
                  "const": "VEC4"
                },
                "subtype": {
                  "const": 13
                }
              }
            },
            "tag": {
              "const": 24
            }
          }
        },
        {
          "type": "object",
          "required": [
            "name",
            "typeInfo",
            "tag"
          ],
          "properties": {
            "name": {
              "const": "Smoothing",
              "description": "Use smooth (continuous) corners instead of circular ones"
            },
            "typeInfo": {
              "type": "object",
              "required": [
                "type"
              ],
              "properties": {
                "type": {
                  "const": "BOOLEAN"
                },
                "subtype": {
                  "const": 0
                }
              }
            },
            "tag": {
              "const": 40
            }
          }
        },
        {
          "type": "object",
          "required": [
            "name",
            "typeInfo",
            "tag"
          ],
          "properties": {
            "name": {
              "const": "Margin",
              "description": "Layout margin: space kept around the layer inside a layout container"
            },
            "typeInfo": {
              "type": "object",
              "required": [
                "type",
                "subtype"
              ],
              "properties": {
                "type": {
                  "const": "VEC4"
                },
                "subtype": {
                  "const": 12
                }
              }
            },
            "tag": {
              "const": 405
            }
          }
        },
        {
          "type": "object",
          "required": [
            "name",
            "typeInfo",
            "tag"
          ],
          "properties": {
            "name": {
              "const": "Color",
              "description": "Stroke color"
            },
            "typeInfo": {
              "type": "object",
              "required": [
                "type"
              ],
              "properties": {
                "type": {
                  "const": "COLOR"
                },
                "subtype": {
                  "const": 0
                }
              }
            },
            "tag": {
              "const": 18
            }
          }
        },
        {
          "type": "object",
          "required": [
            "name",
            "typeInfo",
            "tag"
          ],
          "properties": {
            "name": {
              "const": "Width",
              "description": "Stroke width; 0 draws no stroke"
            },
            "typeInfo": {
              "type": "object",
              "required": [
                "subtype"
              ],
              "properties": {
                "type": {
                  "const": "FLOAT"
                },
                "subtype": {
                  "const": 2
                }
              }
            },
            "tag": {
              "const": 20
            }
          }
        },
        {
          "type": "object",
          "required": [
            "name",
            "typeInfo",
            "tag"
          ],
          "properties": {
            "name": {
              "const": "Start",
              "description": "Stroke start: where along the outline the stroke begins"
            },
            "typeInfo": {
              "type": "object",
              "required": [
                "subtype"
              ],
              "properties": {
                "type": {
                  "const": "FLOAT"
                },
                "subtype": {
                  "const": 6
                }
              }
            },
            "tag": {
              "const": 21
            }
          }
        },
        {
          "type": "object",
          "required": [
            "name",
            "typeInfo",
            "tag"
          ],
          "properties": {
            "name": {
              "const": "End",
              "description": "Stroke end: where along the outline the stroke stops"
            },
            "typeInfo": {
              "type": "object",
              "required": [
                "subtype"
              ],
              "properties": {
                "type": {
                  "const": "FLOAT"
                },
                "subtype": {
                  "const": 6
                }
              }
            },
            "tag": {
              "const": 22
            }
          }
        },
        {
          "type": "object",
          "required": [
            "name",
            "typeInfo",
            "tag"
          ],
          "properties": {
            "name": {
              "const": "Line Cap",
              "description": "Stroke line cap: 0 Butt, 1 Round, 2 Square"
            },
            "typeInfo": {
              "type": "object",
              "required": [
                "type",
                "subtype"
              ],
              "properties": {
                "type": {
                  "const": "INTEGER"
                },
                "subtype": {
                  "const": 2
                }
              }
            },
            "tag": {
              "const": 27
            }
          }
        },
        {
          "type": "object",
          "required": [
            "name",
            "typeInfo",
            "tag"
          ],
          "properties": {
            "name": {
              "const": "Line Join",
              "description": "Stroke line join: 0 Miter, 1 Round, 2 Bevel"
            },
            "typeInfo": {
              "type": "object",
              "required": [
                "type",
                "subtype"
              ],
              "properties": {
                "type": {
                  "const": "INTEGER"
                },
                "subtype": {
                  "const": 2
                }
              }
            },
            "tag": {
              "const": 34
            }
          }
        },
        {
          "type": "object",
          "required": [
            "name",
            "typeInfo",
            "tag"
          ],
          "properties": {
            "name": {
              "const": "Position",
              "description": "Stroke position relative to the edge: 0 Inside, 1 Center, 2 Outside"
            },
            "typeInfo": {
              "type": "object",
              "required": [
                "type",
                "subtype"
              ],
              "properties": {
                "type": {
                  "const": "INTEGER"
                },
                "subtype": {
                  "const": 2
                }
              }
            },
            "tag": {
              "const": 29
            }
          }
        },
        {
          "type": "object",
          "required": [
            "name",
            "typeInfo",
            "tag"
          ],
          "properties": {
            "name": {
              "const": "Color",
              "description": "Shadow color"
            },
            "typeInfo": {
              "type": "object",
              "required": [
                "type",
                "subtype"
              ],
              "properties": {
                "type": {
                  "const": "COLOR"
                },
                "subtype": {
                  "const": 1
                }
              }
            },
            "tag": {
              "const": 160
            }
          }
        },
        {
          "type": "object",
          "required": [
            "name",
            "typeInfo",
            "tag"
          ],
          "properties": {
            "name": {
              "const": "Opacity",
              "description": "Shadow opacity, clamped to 0\u20131; 0 draws no shadow"
            },
            "typeInfo": {
              "type": "object",
              "required": [
                "subtype"
              ],
              "properties": {
                "type": {
                  "const": "FLOAT"
                },
                "subtype": {
                  "const": 6
                }
              }
            },
            "tag": {
              "const": 161
            }
          }
        },
        {
          "type": "object",
          "required": [
            "name",
            "tag"
          ],
          "properties": {
            "name": {
              "const": "Radius",
              "description": "Shadow blur radius, never below 0"
            },
            "typeInfo": {
              "type": "object",
              "required": [],
              "properties": {
                "type": {
                  "const": "FLOAT"
                },
                "subtype": {
                  "const": 0
                }
              }
            },
            "tag": {
              "const": 163
            }
          }
        },
        {
          "type": "object",
          "required": [
            "name",
            "typeInfo",
            "tag"
          ],
          "properties": {
            "name": {
              "const": "Offset",
              "description": "Shadow offset from the layer"
            },
            "typeInfo": {
              "type": "object",
              "required": [
                "type",
                "subtype"
              ],
              "properties": {
                "type": {
                  "const": "VEC2"
                },
                "subtype": {
                  "const": 1
                }
              }
            },
            "tag": {
              "const": 162
            }
          }
        },
        {
          "type": "object",
          "required": [
            "name",
            "typeInfo",
            "tag"
          ],
          "properties": {
            "name": {
              "const": "Scale",
              "description": "Transform scale on X, Y, Z; auto axes copy X"
            },
            "typeInfo": {
              "type": "object",
              "required": [
                "type",
                "subtype"
              ],
              "properties": {
                "type": {
                  "const": "VEC3"
                },
                "subtype": {
                  "const": 6
                }
              }
            },
            "tag": {
              "const": 13
            }
          }
        },
        {
          "type": "object",
          "required": [
            "name",
            "typeInfo",
            "tag"
          ],
          "properties": {
            "name": {
              "const": "Rotation",
              "description": "Transform rotation around X, Y and Z"
            },
            "typeInfo": {
              "type": "object",
              "required": [
                "type",
                "subtype"
              ],
              "properties": {
                "type": {
                  "const": "VEC3"
                },
                "subtype": {
                  "const": 3
                }
              }
            },
            "tag": {
              "const": 4
            }
          }
        },
        {
          "type": "object",
          "required": [
            "name",
            "typeInfo",
            "tag"
          ],
          "properties": {
            "name": {
              "const": "Pivot",
              "description": "Transform origin for Rotation and Scale"
            },
            "typeInfo": {
              "type": "object",
              "required": [
                "type",
                "subtype"
              ],
              "properties": {
                "type": {
                  "const": "VEC3"
                },
                "subtype": {
                  "const": 5
                }
              }
            },
            "tag": {
              "const": 5
            }
          }
        },
        {
          "type": "object",
          "required": [
            "name",
            "typeInfo",
            "tag"
          ],
          "properties": {
            "name": {
              "const": "Blend Mode",
              "description": "How the layer composites over what is behind it: 0 Normal, 1 Darken, 2 Multiply, 3 Color Burn, 4 Lighten, 5 Screen, 6 Color Dodge, 7 Overlay, 8 Soft Light, 9 Hard Light, 10 Difference, 11 Exclusion, 12 Hue, 13 Saturation, 14 Color, 15 Luminosity, 16 Plus Lighter, 17 Plus Darker"
            },
            "typeInfo": {
              "type": "object",
              "required": [
                "type",
                "subtype"
              ],
              "properties": {
                "type": {
                  "const": "INTEGER"
                },
                "subtype": {
                  "const": 2
                }
              }
            },
            "tag": {
              "const": 38
            }
          }
        },
        {
          "type": "object",
          "required": [
            "name",
            "typeInfo",
            "tag"
          ],
          "properties": {
            "name": {
              "const": "Effects",
              "description": "Filter effects applied to the layer's content"
            },
            "typeInfo": {
              "type": "object",
              "required": [
                "type"
              ],
              "properties": {
                "type": {
                  "const": "LAYER_EFFECTS"
                },
                "subtype": {
                  "const": 0
                }
              }
            },
            "tag": {
              "const": 39
            }
          }
        }
      ],
      "minItems": 28
    },
    "outputs": {
      "type": "array",
      "prefixItems": [
        {
          "type": "object",
          "required": [
            "typeInfo",
            "tag"
          ],
          "properties": {
            "typeInfo": {
              "type": "object",
              "required": [
                "type"
              ],
              "properties": {
                "type": {
                  "const": "IMAGE"
                },
                "subtype": {
                  "const": 0
                }
              }
            },
            "tag": {
              "const": 37
            }
          }
        },
        {
          "type": "object",
          "required": [
            "name",
            "typeInfo",
            "tag"
          ],
          "properties": {
            "name": {
              "const": "Natural Size",
              "description": "Width and height of the image in points"
            },
            "typeInfo": {
              "type": "object",
              "required": [
                "type",
                "subtype"
              ],
              "properties": {
                "type": {
                  "const": "VEC2"
                },
                "subtype": {
                  "const": 2
                }
              }
            },
            "tag": {
              "const": 1004
            }
          }
        },
        {
          "type": "object",
          "required": [
            "name",
            "tag"
          ],
          "properties": {
            "name": {
              "const": "Scale",
              "description": "The image's pixel density, such as 2 for a @2x image"
            },
            "typeInfo": {
              "type": "object",
              "required": [],
              "properties": {
                "type": {
                  "const": "FLOAT"
                },
                "subtype": {
                  "const": 0
                }
              }
            },
            "tag": {
              "const": 1003
            }
          }
        },
        {
          "type": "object",
          "required": [
            "name",
            "typeInfo",
            "tag"
          ],
          "properties": {
            "name": {
              "const": "Loading",
              "description": "True while the URL image is downloading"
            },
            "typeInfo": {
              "type": "object",
              "required": [
                "type"
              ],
              "properties": {
                "type": {
                  "const": "BOOLEAN"
                },
                "subtype": {
                  "const": 0
                }
              }
            },
            "tag": {
              "const": 2001
            }
          }
        }
      ],
      "minItems": 4
    }
  },
  "$defs": {
    "diamond_engine_PatchF": {
      "type": "object",
      "properties": {
        "identifier": {
          "type": "integer",
          "minimum": 0,
          "maximum": 18446744073709551615,
          "default": 0
        },
        "builtin": {
          "$ref": "#/$defs/diamond_engine_Builtin",
          "default": "DO_NOTHING"
        },
        "prototype": {
          "type": "string"
        },
        "layerHierarchy": {
          "$ref": "#/$defs/diamond_engine_ModelLayerF"
        },
        "name": {
          "type": "string"
        },
        "inputs": {
          "type": "array",
          "items": {
            "$ref": "#/$defs/diamond_engine_PortF"
          }
        },
        "outputs": {
          "type": "array",
          "items": {
            "$ref": "#/$defs/diamond_engine_PortF"
          }
        },
        "replaceableBuiltins": {
          "type": "array",
          "items": {
            "type": "string"
          }
        },
        "editorData": {
          "$ref": "#/$defs/diamond_engine_UnstructuredF"
        },
        "subpatches": {
          "type": "array",
          "items": {
            "$ref": "#/$defs/diamond_engine_PatchF"
          }
        },
        "connections": {
          "type": "array",
          "items": {
            "$ref": "#/$defs/diamond_engine_ConnectionF"
          }
        },
        "kind": {
          "$ref": "#/$defs/diamond_engine_PatchKind",
          "default": "UNKNOWN"
        },
        "freezePortTag": {
          "type": "integer",
          "minimum": 0,
          "maximum": 18446744073709551615,
          "deprecated": true,
          "default": 0
        },
        "componentReference": {
          "$ref": "#/$defs/diamond_engine_ComponentReferenceF"
        }
      },
      "additionalProperties": false
    },
    "diamond_engine_ComponentReferenceF": {
      "type": "object",
      "properties": {
        "mainUUID": {
          "$ref": "#/$defs/diamond_engine_ComponentReferenceMainUUIDF"
        },
        "sourceUUID": {
          "$ref": "#/$defs/diamond_engine_ComponentReferenceSourceUUIDF"
        },
        "versionUUID": {
          "$ref": "#/$defs/diamond_engine_ComponentReferenceVersionUUIDF"
        },
        "legacyPrototype": {
          "type": "string"
        }
      },
      "additionalProperties": false
    },
    "diamond_engine_ComponentReferenceVersionUUIDF": {
      "type": "object",
      "properties": {
        "uuid": {
          "type": "string"
        }
      },
      "additionalProperties": false
    },
    "diamond_engine_ComponentReferenceSourceUUIDF": {
      "type": "object",
      "properties": {
        "uuid": {
          "type": "string"
        }
      },
      "additionalProperties": false
    },
    "diamond_engine_ComponentReferenceMainUUIDF": {
      "type": "object",
      "properties": {
        "uuid": {
          "type": "string"
        }
      },
      "additionalProperties": false
    },
    "diamond_engine_PatchKind": {
      "type": "string",
      "enum": [
        "UNKNOWN",
        "ROOT",
        "COMPONENT",
        "BUILTIN",
        "BUILTIN_INSTANCE",
        "COMPONENT_INSTANCE"
      ]
    },
    "diamond_engine_ConnectionF": {
      "type": "object",
      "properties": {
        "fromPatch": {
          "type": "integer",
          "minimum": 0,
          "maximum": 18446744073709551615,
          "default": 0
        },
        "fromPort": {
          "type": "integer",
          "minimum": 0,
          "maximum": 18446744073709551615,
          "default": 0
        },
        "toPatch": {
          "type": "integer",
          "minimum": 0,
          "maximum": 18446744073709551615,
          "default": 0
        },
        "toPort": {
          "type": "integer",
          "minimum": 0,
          "maximum": 18446744073709551615,
          "default": 0
        }
      },
      "additionalProperties": false
    },
    "diamond_engine_UnstructuredF": {
      "type": "object",
      "properties": {
        "type": {
          "$ref": "#/$defs/diamond_engine_UnstructuredType",
          "default": "UNDEFINED"
        },
        "mapVal": {
          "type": "array",
          "items": {
            "$ref": "#/$defs/diamond_engine_MapF"
          }
        },
        "arrayVal": {
          "$ref": "#/$defs/diamond_engine_ArrayF"
        },
        "floatVal": {
          "type": "number",
          "default": 0.0
        },
        "intVal": {
          "type": "integer",
          "minimum": -9223372036854775808,
          "maximum": 9223372036854775807,
          "default": 0
        },
        "strVal": {
          "type": "string"
        },
        "resourceVal": {
          "$ref": "#/$defs/diamond_engine_ResourceReferenceF"
        },
        "boolVal": {
          "type": "boolean",
          "default": false
        }
      },
      "additionalProperties": false
    },
    "diamond_engine_ResourceReferenceF": {
      "type": "object",
      "properties": {
        "type": {
          "$ref": "#/$defs/diamond_engine_Type",
          "default": "IMAGE"
        },
        "identifier": {
          "type": "integer",
          "minimum": 0,
          "maximum": 18446744073709551615,
          "default": 0
        }
      },
      "additionalProperties": false
    },
    "diamond_engine_Type": {
      "type": "string",
      "enum": [
        "FLOAT",
        "VEC2",
        "VEC3",
        "VEC4",
        "BOOLEAN",
        "INTEGER",
        "IMAGE",
        "VIDEO",
        "SOUND",
        "PATH",
        "STRING",
        "UNSTRUCTURED",
        "DATAFILE",
        "SCRIPT",
        "DIMENSION",
        "DIMENSION_VEC2",
        "TEXT_ATTRIBUTES",
        "SPACING",
        "SPACING_VEC2",
        "KEYFRAMES",
        "PHOTO_LIBRARY_ASSET",
        "PATCH_INDEX_PATH",
        "SPARK_EFFECT",
        "LAYER_EFFECTS",
        "LOTTIE_ANIMATION",
        "RAW_DATA",
        "MODEL_3D",
        "COLOR"
      ]
    },
    "diamond_engine_ArrayF": {
      "type": "object",
      "properties": {
        "value": {
          "type": "array",
          "items": {
            "$ref": "#/$defs/diamond_engine_UnstructuredF"
          }
        }
      },
      "additionalProperties": false
    },
    "diamond_engine_MapF": {
      "type": "object",
      "properties": {
        "key": {
          "type": "string"
        },
        "value": {
          "$ref": "#/$defs/diamond_engine_UnstructuredF"
        }
      },
      "required": [
        "key"
      ],
      "additionalProperties": false
    },
    "diamond_engine_UnstructuredType": {
      "type": "string",
      "enum": [
        "UNDEFINED",
        "MAP",
        "ARRAY",
        "FLOAT",
        "INTEGER",
        "ID",
        "STRING",
        "RESOURCE_REFERENCE",
        "BOOLEAN"
      ]
    },
    "diamond_engine_PortF": {
      "type": "object",
      "properties": {
        "identifier": {
          "type": "integer",
          "minimum": 0,
          "maximum": 18446744073709551615,
          "default": 0
        },
        "tag": {
          "type": "integer",
          "minimum": 0,
          "maximum": 18446744073709551615,
          "default": 0
        },
        "name": {
          "type": "string"
        },
        "typeInfo": {
          "$ref": "#/$defs/diamond_engine_TypeInfoF"
        },
        "defaultValue": {
          "$ref": "#/$defs/diamond_engine_ValueF"
        },
        "editorData": {
          "$ref": "#/$defs/diamond_engine_UnstructuredF"
        },
        "loopBehavior": {
          "$ref": "#/$defs/diamond_engine_PortLoopBehavior",
          "default": "Default"
        },
        "virtualPortID": {
          "type": "integer",
          "minimum": 0,
          "maximum": 18446744073709551615,
          "default": 0
        }
      },
      "additionalProperties": false
    },
    "diamond_engine_PortLoopBehavior": {
      "type": "string",
      "enum": [
        "Default",
        "InputPassthrough",
        "InputLoop",
        "OutputAppend"
      ]
    },
    "diamond_engine_ValueF": {
      "type": "object",
      "properties": {
        "type": {
          "$ref": "#/$defs/diamond_engine_Type",
          "default": "FLOAT"
        },
        "floatVal": {
          "type": "number",
          "default": 0.0
        },
        "float2Val": {
          "$ref": "#/$defs/diamond_engine_FloatVec2F"
        },
        "float3Val": {
          "$ref": "#/$defs/diamond_engine_FloatVec3F"
        },
        "float4Val": {
          "$ref": "#/$defs/diamond_engine_FloatVec4F"
        },
        "floatMatVal": {
          "$ref": "#/$defs/diamond_engine_FloatMat4F",
          "deprecated": true
        },
        "boolVal": {
          "type": "boolean",
          "default": false
        },
        "intVal": {
          "type": "integer",
          "minimum": -9223372036854775808,
          "maximum": 9223372036854775807,
          "default": 0
        },
        "strVal": {
          "type": "string"
        },
        "pathVal": {
          "$ref": "#/$defs/diamond_engine_PathF"
        },
        "unstructuredVal": {
          "$ref": "#/$defs/diamond_engine_UnstructuredF"
        },
        "dimensionVal": {
          "$ref": "#/$defs/diamond_engine_DimensionF"
        },
        "dimensionVec2Val": {
          "$ref": "#/$defs/diamond_engine_DimensionVec2F"
        },
        "textAttributesVal": {
          "$ref": "#/$defs/diamond_engine_TextAttributesF"
        },
        "spacingVal": {
          "$ref": "#/$defs/diamond_engine_SpacingF"
        },
        "spacingVec2Val": {
          "$ref": "#/$defs/diamond_engine_SpacingVec2F"
        },
        "patchIndexPathVal": {
          "$ref": "#/$defs/diamond_engine_PatchIndexPathF"
        },
        "sourcePortID": {
          "type": "integer",
          "minimum": 0,
          "maximum": 18446744073709551615,
          "default": 0
        },
        "layerEffectsVal": {
          "$ref": "#/$defs/diamond_engine_LayerEffectsF"
        },
        "rawDataVal": {
          "$ref": "#/$defs/diamond_engine_RawDataF"
        },
        "gradientColorVal": {
          "$ref": "#/$defs/diamond_engine_GradientColorF"
        }
      },
      "additionalProperties": false
    },
    "diamond_engine_GradientColorF": {
      "type": "object",
      "properties": {
        "gradientStops": {
          "type": "array",
          "items": {
            "$ref": "#/$defs/diamond_engine_GradientStopF"
          }
        },
        "type": {
          "$ref": "#/$defs/diamond_engine_GradientColorType",
          "default": "NONE"
        },
        "startPosition": {
          "$ref": "#/$defs/diamond_engine_FloatVec2F"
        },
        "endPosition": {
          "$ref": "#/$defs/diamond_engine_FloatVec2F"
        },
        "ratio": {
          "type": "number",
          "default": 1
        }
      },
      "additionalProperties": false
    },
    "diamond_engine_FloatVec2F": {
      "type": "object",
      "properties": {
        "x": {
          "type": "number",
          "default": 0.0
        },
        "y": {
          "type": "number",
          "default": 0.0
        }
      },
      "additionalProperties": false
    },
    "diamond_engine_GradientColorType": {
      "type": "string",
      "enum": [
        "NONE",
        "LINEAR",
        "RADIAL"
      ]
    },
    "diamond_engine_GradientStopF": {
      "type": "object",
      "properties": {
        "position": {
          "type": "number",
          "default": 0.0
        },
        "color": {
          "$ref": "#/$defs/diamond_engine_FloatVec4F"
        }
      },
      "additionalProperties": false
    },
    "diamond_engine_FloatVec4F": {
      "type": "object",
      "properties": {
        "x": {
          "type": "number",
          "default": 0.0
        },
        "y": {
          "type": "number",
          "default": 0.0
        },
        "z": {
          "type": "number",
          "default": 0.0
        },
        "w": {
          "type": "number",
          "default": 0.0
        }
      },
      "additionalProperties": false
    },
    "diamond_engine_RawDataF": {
      "type": "object",
      "properties": {
        "data_": {
          "type": "array",
          "items": {
            "type": "integer",
            "minimum": 0,
            "maximum": 255
          }
        }
      },
      "additionalProperties": false
    },
    "diamond_engine_LayerEffectsF": {
      "type": "object",
      "properties": {
        "effects": {
          "type": "array",
          "items": {
            "$ref": "#/$defs/diamond_engine_LayerEffectF"
          }
        }
      },
      "additionalProperties": false
    },
    "diamond_engine_LayerEffectF": {
      "type": "object",
      "properties": {
        "filterName": {
          "type": "string"
        },
        "filterInputKey": {
          "type": "string"
        },
        "currentValue": {
          "type": "number",
          "default": 0.0
        },
        "additionalParameters": {
          "$ref": "#/$defs/diamond_engine_UnstructuredF"
        }
      },
      "additionalProperties": false
    },
    "diamond_engine_PatchIndexPathF": {
      "type": "object",
      "properties": {
        "path": {
          "type": "array",
          "items": {
            "$ref": "#/$defs/diamond_engine_PatchIDLoopIndexF"
          }
        }
      },
      "additionalProperties": false
    },
    "diamond_engine_PatchIDLoopIndexF": {
      "type": "object",
      "properties": {
        "patchID": {
          "type": "integer",
          "minimum": 0,
          "maximum": 18446744073709551615,
          "default": 0
        },
        "loopIndex": {
          "type": "integer",
          "minimum": 0,
          "maximum": 18446744073709551615,
          "default": 0
        }
      },
      "additionalProperties": false
    },
    "diamond_engine_SpacingVec2F": {
      "type": "object",
      "properties": {
        "x": {
          "$ref": "#/$defs/diamond_engine_SpacingF"
        },
        "y": {
          "$ref": "#/$defs/diamond_engine_SpacingF"
        }
      },
      "additionalProperties": false
    },
    "diamond_engine_SpacingF": {
      "type": "object",
      "properties": {
        "type": {
          "$ref": "#/$defs/diamond_engine_SpacingType",
          "default": "FIXED"
        },
        "value": {
          "type": "number",
          "default": 0.0
        }
      },
      "additionalProperties": false
    },
    "diamond_engine_SpacingType": {
      "type": "string",
      "enum": [
        "FIXED",
        "BETWEEN",
        "AROUND"
      ]
    },
    "diamond_engine_TextAttributesF": {
      "type": "object",
      "properties": {
        "length": {
          "type": "integer",
          "minimum": 0,
          "maximum": 18446744073709551615,
          "default": 0
        },
        "attributes": {
          "type": "array",
          "items": {
            "$ref": "#/$defs/diamond_engine_TextAttributeF"
          }
        }
      },
      "additionalProperties": false
    },
    "diamond_engine_TextAttributeF": {
      "type": "object",
      "properties": {
        "range": {
          "$ref": "#/$defs/diamond_engine_RangeF"
        },
        "fontName": {
          "type": "string"
        },
        "fontSize": {
          "$ref": "#/$defs/diamond_engine_OptionalFloat"
        },
        "foregroundColorLegacy": {
          "$ref": "#/$defs/diamond_engine_FloatVec4F"
        },
        "backgroundColorLegacy": {
          "$ref": "#/$defs/diamond_engine_FloatVec4F"
        },
        "strokeColorLegacy": {
          "$ref": "#/$defs/diamond_engine_FloatVec4F"
        },
        "strokeWidth": {
          "$ref": "#/$defs/diamond_engine_OptionalFloat"
        },
        "characterSpacing": {
          "$ref": "#/$defs/diamond_engine_OptionalFloat"
        },
        "lineHeight": {
          "$ref": "#/$defs/diamond_engine_OptionalFloat"
        },
        "paragraphSpacing": {
          "$ref": "#/$defs/diamond_engine_OptionalFloat"
        },
        "decoratorStyle": {
          "$ref": "#/$defs/diamond_engine_OptionalTextDecorator"
        },
        "textTransform": {
          "$ref": "#/$defs/diamond_engine_OptionalTextTransform"
        },
        "link": {
          "type": "string"
        },
        "textStyleIdentifier": {
          "type": "string"
        },
        "colorStyleIdentifier": {
          "type": "string"
        },
        "foregroundColor": {
          "$ref": "#/$defs/diamond_engine_GradientColorF"
        },
        "backgroundColor": {
          "$ref": "#/$defs/diamond_engine_GradientColorF"
        },
        "strokeColor": {
          "$ref": "#/$defs/diamond_engine_GradientColorF"
        },
        "fontDescriptor": {
          "$ref": "#/$defs/diamond_engine_UnstructuredF"
        }
      },
      "additionalProperties": false
    },
    "diamond_engine_OptionalTextTransform": {
      "type": "object",
      "properties": {
        "hasValue": {
          "type": "boolean",
          "default": false
        },
        "value": {
          "$ref": "#/$defs/diamond_engine_TextTransformType",
          "default": "None"
        }
      },
      "additionalProperties": false
    },
    "diamond_engine_TextTransformType": {
      "type": "string",
      "enum": [
        "None",
        "Uppercase",
        "Lowercase",
        "Capitalize"
      ]
    },
    "diamond_engine_OptionalTextDecorator": {
      "type": "object",
      "properties": {
        "hasValue": {
          "type": "boolean",
          "default": false
        },
        "value": {
          "$ref": "#/$defs/diamond_engine_TextDecoratorStyle",
          "default": "None"
        }
      },
      "additionalProperties": false
    },
    "diamond_engine_TextDecoratorStyle": {
      "type": "string",
      "enum": [
        "None",
        "UnderlineSingle",
        "UnderlineDouble",
        "StrikeThroughSingle",
        "StrikeThroughDouble"
      ]
    },
    "diamond_engine_OptionalFloat": {
      "type": "object",
      "properties": {
        "hasValue": {
          "type": "boolean",
          "default": false
        },
        "value": {
          "type": "number",
          "default": 0.0
        }
      },
      "additionalProperties": false
    },
    "diamond_engine_RangeF": {
      "type": "object",
      "properties": {
        "location": {
          "type": "integer",
          "minimum": 0,
          "maximum": 18446744073709551615,
          "default": 0
        },
        "length": {
          "type": "integer",
          "minimum": 0,
          "maximum": 18446744073709551615,
          "default": 0
        }
      },
      "additionalProperties": false
    },
    "diamond_engine_DimensionVec2F": {
      "type": "object",
      "properties": {
        "x": {
          "$ref": "#/$defs/diamond_engine_DimensionF"
        },
        "y": {
          "$ref": "#/$defs/diamond_engine_DimensionF"
        }
      },
      "additionalProperties": false
    },
    "diamond_engine_DimensionF": {
      "type": "object",
      "properties": {
        "type": {
          "$ref": "#/$defs/diamond_engine_DimensionType",
          "default": "FIXED"
        },
        "value": {
          "type": "number",
          "default": 0.0
        }
      },
      "additionalProperties": false
    },
    "diamond_engine_DimensionType": {
      "type": "string",
      "enum": [
        "FIXED",
        "AUTO",
        "GROW",
        "PERCENTAGE"
      ]
    },
    "diamond_engine_PathF": {
      "type": "object",
      "properties": {
        "elements": {
          "type": "array",
          "items": {
            "$ref": "#/$defs/diamond_engine_PathElementF"
          }
        },
        "identifier": {
          "type": "integer",
          "minimum": 0,
          "maximum": 18446744073709551615,
          "default": 0
        }
      },
      "additionalProperties": false
    },
    "diamond_engine_PathElementF": {
      "type": "object",
      "properties": {
        "instruction": {
          "$ref": "#/$defs/diamond_engine_PathInstruction",
          "default": "MoveTo"
        },
        "points": {
          "type": "array",
          "items": {
            "$ref": "#/$defs/diamond_engine_FloatVec2F"
          }
        }
      },
      "additionalProperties": false
    },
    "diamond_engine_PathInstruction": {
      "type": "string",
      "enum": [
        "MoveTo",
        "LineTo",
        "CurveTo",
        "QuadCurveTo",
        "Close",
        "Arc"
      ]
    },
    "diamond_engine_FloatMat4F": {
      "type": "object",
      "properties": {
        "m11": {
          "type": "number",
          "default": 0.0
        },
        "m12": {
          "type": "number",
          "default": 0.0
        },
        "m13": {
          "type": "number",
          "default": 0.0
        },
        "m14": {
          "type": "number",
          "default": 0.0
        },
        "m21": {
          "type": "number",
          "default": 0.0
        },
        "m22": {
          "type": "number",
          "default": 0.0
        },
        "m23": {
          "type": "number",
          "default": 0.0
        },
        "m24": {
          "type": "number",
          "default": 0.0
        },
        "m31": {
          "type": "number",
          "default": 0.0
        },
        "m32": {
          "type": "number",
          "default": 0.0
        },
        "m33": {
          "type": "number",
          "default": 0.0
        },
        "m34": {
          "type": "number",
          "default": 0.0
        },
        "m41": {
          "type": "number",
          "default": 0.0
        },
        "m42": {
          "type": "number",
          "default": 0.0
        },
        "m43": {
          "type": "number",
          "default": 0.0
        },
        "m44": {
          "type": "number",
          "default": 0.0
        }
      },
      "additionalProperties": false
    },
    "diamond_engine_FloatVec3F": {
      "type": "object",
      "properties": {
        "x": {
          "type": "number",
          "default": 0.0
        },
        "y": {
          "type": "number",
          "default": 0.0
        },
        "z": {
          "type": "number",
          "default": 0.0
        }
      },
      "additionalProperties": false
    },
    "diamond_engine_TypeInfoF": {
      "type": "object",
      "properties": {
        "type": {
          "$ref": "#/$defs/diamond_engine_Type",
          "default": "FLOAT"
        },
        "subtype": {
          "type": "integer",
          "minimum": -128,
          "maximum": 127,
          "default": 0
        },
        "minimumValue": {
          "$ref": "#/$defs/diamond_engine_ValueF"
        },
        "maximumValue": {
          "$ref": "#/$defs/diamond_engine_ValueF"
        },
        "autoSentinelValue": {
          "$ref": "#/$defs/diamond_engine_ValueF"
        },
        "dependencyVector": {
          "type": "array",
          "items": {
            "type": "integer",
            "minimum": 0,
            "maximum": 255
          }
        }
      },
      "additionalProperties": false
    },
    "diamond_engine_ModelLayerF": {
      "type": "object",
      "properties": {
        "identifier": {
          "type": "integer",
          "minimum": 0,
          "maximum": 18446744073709551615,
          "default": 0
        },
        "sublayers": {
          "type": "array",
          "items": {
            "$ref": "#/$defs/diamond_engine_ModelLayerF"
          }
        },
        "maskedLayers": {
          "type": "array",
          "items": {
            "$ref": "#/$defs/diamond_engine_ModelLayerF"
          }
        },
        "layerIndex": {
          "type": "integer",
          "minimum": 0,
          "maximum": 18446744073709551615,
          "deprecated": true,
          "default": 0
        }
      },
      "additionalProperties": false
    },
    "diamond_engine_Builtin": {
      "type": "string",
      "enum": [
        "DO_NOTHING",
        "ADDITION",
        "SUBTRACTION",
        "MULTIPLICATION",
        "DIVISION",
        "MODULO",
        "MINIMUM",
        "MAXIMUM",
        "TRANSITION",
        "PROGRESS",
        "CLIP",
        "ROUND",
        "LENGTH",
        "ARCTANGENT",
        "SINE",
        "COSINE",
        "POWER",
        "SQUARE_ROOT",
        "ABSOLUTE_VALUE",
        "REVERSE_PROGRESS",
        "COMMENT",
        "DEBUG_OUTPUT_LOG",
        "OR",
        "AND",
        "NOT",
        "COMPARE_EQ",
        "COMPARE_GT",
        "COMPARE_LT",
        "COMPARE_GTEQ",
        "COMPARE_LTEQ",
        "COMPARE_EQ_APPROX",
        "OPTION_PICKER",
        "SPLITTER",
        "DELAY_1",
        "SWITCH",
        "BOUNCY",
        "PULSE",
        "SAMPLE_HOLD",
        "COUNTER",
        "REPEATING_PULSE",
        "DELAY",
        "MOMENTUM_SCROLLING",
        "BOUNCY_CONVERTER",
        "OPTION_SWITCH",
        "SMOOTH_VALUE",
        "CLASSIC_ANIMATION",
        "REPEATING_MOTION",
        "CURVE",
        "RANDOM",
        "COMBINER",
        "COMBINER_BASIC",
        "OPTION_SENDER",
        "PULSE_ON_START",
        "WAIT_TIMER",
        "PULSE_ON_CHANGE",
        "OPTION_EQUALS",
        "CUBIC_BEZIER",
        "CUBIC_BEZIER_ANIMATION",
        "SPRING_ANIMATION",
        "SPRING_CONVERTER",
        "BLUR_LAYER_EFFECT",
        "BRIGHTNESS_LAYER_EFFECT",
        "CONTRAST_LAYER_EFFECT",
        "SATURATION_LAYER_EFFECT",
        "HUE_ROTATE_LAYER_EFFECT",
        "INVERT_LAYER_EFFECT",
        "SEPIA_LAYER_EFFECT",
        "LAYER_EFFECT_COMBINER",
        "OPTION_EQUALS_2",
        "EDR_GAIN_LAYER_EFFECT",
        "METEOR_LAYER_EFFECT",
        "MULTIPLY_COLOR_LAYER_EFFECT",
        "COLOR_ADD_LAYER_EFFECT",
        "COLOR_SUBTRACT_LAYER_EFFECT",
        "ALPHA_THRESHOLD_LAYER_EFFECT",
        "LUMINANCE_TO_ALPHA_LAYER_EFFECT",
        "CHROMATIC_ABERRATION_LAYER_EFFECT",
        "DISPLACEMENT_MAP_LAYER_EFFECT",
        "VARIABLE_BLUR_LAYER_EFFECT",
        "DISTANCE_FIELD_LAYER_EFFECT",
        "SRL_LAYER_EFFECT",
        "COMPRESS_LUMINANCE_LAYER_EFFECT",
        "VIBRANT_LIGHT_LAYER_EFFECT",
        "VIBRANT_DARK_LAYER_EFFECT",
        "VIBRANT_LUMINANCE_CURVE_IGNORE_ALPHA_LAYER_EFFECT",
        "LIMIT_AVERAGE_PIXEL_LUMINANCE_LAYER_EFFECT",
        "SDR_NORMALIZE_LAYER_EFFECT",
        "EDR_GAIN_MULTIPLY_LAYER_EFFECT",
        "LUMINANCE_MAP_LAYER_EFFECT",
        "LUMINANCE_CURVE_MAP_LAYER_EFFECT",
        "LUT_LAYER_EFFECT",
        "CURVES_LAYER_EFFECT",
        "ALPHA_SMOOTH_THRESHOLD_LAYER_EFFECT",
        "CHROMATIC_ABERRATION_MAP_LAYER_EFFECT",
        "FLUID_SPRING_ANIMATION",
        "FLUID_SPRING_CONVERTER",
        "TIME",
        "MOUSE",
        "DEVICE_INFO",
        "TRACKPAD",
        "KEYBOARD",
        "TOUCHES",
        "BROWSER_CHROME",
        "BROWSER_BUTTONS",
        "MOTION",
        "DATE_TIME_FORMATTER",
        "DEVICE_TIME",
        "DEVICE_BUTTON",
        "GAME_CONTROLLER",
        "DEVICE_ORIENTATION",
        "STOPWATCH",
        "MOUSE_CURSOR",
        "DEVICE_IDENTIFIER",
        "VIRTUAL_TOUCH",
        "SMART_GLASSES_DEVICE",
        "SMART_GLASSES_LED",
        "SMART_GLASSES_AUDIO",
        "SMART_GLASSES_MEDIA",
        "GLASSES_MICROPHONE",
        "GLASSES_SPEAKER",
        "GLASSES_MDNS",
        "SG_EMG_GESTURE",
        "SHAPE_ROUND_RECT",
        "SHAPE_RECT",
        "SHAPE_CIRCLE",
        "SHAPE_TRIANGLE",
        "SHAPE_ELLIPSE",
        "SHAPE_TRANSFORM",
        "SHAPE_UNION",
        "LAYER",
        "SHAPE_LAYER",
        "TEXT_LAYER",
        "MODEL_LAYER",
        "COLOR_FILL_LAYER",
        "PARTICLE_LAYER",
        "GRADIENT_LAYER",
        "VIDEO_LAYER",
        "SUBLAYER_CONTAINER",
        "PRIVATE_BLUR_LAYER",
        "TEXT_INPUT_LAYER",
        "YOGA_LAYER",
        "HLS_LAYER",
        "KEYFRAMES1_LAYER",
        "RECTANGLE_LAYER",
        "ELLIPSE_LAYER",
        "JAVASCRIPT_LAYER",
        "KEYFRAMES_LAYER",
        "ILLUSTRATION_LAYER",
        "IMAGE_LAYER",
        "STATIC_MAP_LAYER",
        "LOTTIE_LAYER",
        "PRIVATE_REFLECTIVE_LAYER",
        "EMBODIMENT_LAYER",
        "LAYER_3D_SCENE_GROUP",
        "SHADER_LAYER",
        "CLONE_LAYER",
        "PRIVATE_REFLECTIVE_CONTAINER",
        "PRIVATE_REFLECTIVE_ELEMENT",
        "MAP_VIEW_LAYER",
        "LAYER_END",
        "LAYER_INFO",
        "VIDEO_INFO",
        "SOUND_PLAYER",
        "CAMERA",
        "MICROPHONE",
        "IMAGE_INFO",
        "FACE_DETECTION",
        "TEXT_INPUT_INFO",
        "HAPTIC_PLAYER",
        "SNAPSHOT",
        "PHOTO_LIBRARY",
        "AUDIO_METERING",
        "CONVERT_POSITION",
        "GPS",
        "PHOTO_ALBUMS",
        "PHOTO_MEDIA_INFO",
        "QR_DETECTION",
        "SALIENCY_DETECTION",
        "SPARK_PLAYER",
        "SPARK_EFFECT_INFO",
        "KEYBOARD_INFO",
        "SPEECH_SYNTHESIS",
        "SPARK_FILE_ASSET_REPLACER",
        "OBJECT_DETECTION",
        "WORLD_TRACKING",
        "HAND_JOINT_DETECTION",
        "TEXT_SIZE",
        "TEXT_LENGTH",
        "TEXT_SUBSTRING",
        "TEXT_PREFIX",
        "TEXT_SUFFIX",
        "TEXT_TRANSFORM",
        "TEXT_STYLE",
        "TEXT_STYLE_BUILDER",
        "TEXT_REPLACE",
        "TEXT_SPLIT_BY_TOKEN",
        "INTERACTION",
        "HOVER",
        "SCROLL",
        "SCROLL_SETTINGS",
        "GESTURE",
        "MAKE_VEC2",
        "MAKE_VEC3",
        "MAKE_VEC4",
        "GET_VEC2",
        "GET_VEC3",
        "GET_VEC4",
        "RGB_COLOR",
        "HSL_COLOR",
        "COLOR_TO_RGB",
        "COLOR_TO_HSL",
        "HEX_COLOR",
        "COLOR_TO_HEX",
        "ACCENT_COLOR",
        "MAKE_SPACING_VEC2",
        "GET_SPACING_VEC2",
        "GRADIENT_BUILDER",
        "STRUCTURE_NONE",
        "STRUCTURE_FORMATTER",
        "ARRAY_INDEX",
        "OBJECT_KEY",
        "ARRAY_COUNT",
        "PORT_NAME_DICT",
        "ARRAY_APPEND",
        "ARRAY_BUILDER",
        "SUBARRAY",
        "DATA_FILE",
        "JSON_OBJECT",
        "SET_OBJECT_FOR_KEY",
        "STRUCTURE_PATH",
        "INDEX_OF",
        "CONTAINS",
        "ARRAY_REVERSE",
        "ARRAY_SORT",
        "GET_KEYS",
        "ARRAY_JOIN",
        "JSON_TO_SHAPE",
        "JSON_TO_LOTTIE",
        "OBJECT_JOIN",
        "TEXT_TO_JSON",
        "MAKE_LOOP",
        "LOOP_RUNNING_TOTAL",
        "ARRAY_TO_LOOP",
        "LOOP_FILTER",
        "LOOP_ANY",
        "LOOP_TO_ARRAY",
        "LOOP_BUILDER",
        "LOOP_COUNT",
        "LOOP_SELECT",
        "LOOP_JOIN",
        "LOOP_SUM",
        "LOOP_APPEND",
        "LOOP_INSERT",
        "LOOP_REMOVE",
        "LOOP_DELETE",
        "LOOP_SHUFFLE",
        "LOOP_REVERSE",
        "LOOP_DEDUPE",
        "LOOP_REPLACE",
        "NETWORK_REQUEST",
        "INTERNAL_FBAPP_INFO",
        "RESTART_PROTOTYPE",
        "FACEBOOK_LOGIN",
        "BASE64_ENCODE",
        "BASE64_DECODE",
        "OPEN_URL",
        "WEBSOCKET_CONNECT",
        "WEBSOCKET_SEND",
        "WEBSOCKET_RECEIVE",
        "BLUETOOTH_MANAGER",
        "BLUETOOTH_DEVICE",
        "BLUETOOTH_SEND",
        "BLUETOOTH_RECEIVE",
        "JAVASCRIPT",
        "JAVASCRIPT_EXPRESSION",
        "VARIABLE_BROADCASTER",
        "VARIABLE_RECEIVER",
        "INVALID_VARIANTS",
        "IGNORED_VARIANTS",
        "VIEW_3D_LAYER",
        "MODEL_3D_LAYER",
        "GROUP_3D_LAYER",
        "LAYER_3D_END"
      ]
    }
  }
}
```
