---
name: Text Layer
prototype: builtin.layer.text
category: Basics
layer: true
container: false
stateful: false
deviceFunction: false
component: false
variableType: false
keywords: [text, label, string, typography, font, type, heading, caption, copy, paragraph, rich text, styled text, title]
aliases: []
shortcut: null
libraryTags: []
availableInComponentsOnly: false
---

## Short Description

Display styled text on the canvas, from a single label to a paragraph with mixed styles.

## Pseudocode

```
textLayer(text, font, fontSize, color, ...) -> renders text  // auto Size fits the text; no outputs
```

## Description

The Text Layer draws a string on the canvas with a chosen font, size, color, alignment, spacing, decoration and letter case, plus the usual layer controls for position, size, opacity, shadow, stroke, transform and blending. By default it sizes itself to fit its text. Styling made on part of the text in the editor, and text styles connected to Style Override, let one layer show mixed styles across different character ranges.

## Ports

### Inputs

| Name               | Type               | typeInfo                               | Default                | Loop           | Category   | Description | Tag |
|--------------------|--------------------|----------------------------------------|------------------------|----------------|------------|-------------|-----|
| Enable             | Boolean            | `BOOLEAN`                              | true                   | Loop the Patch |            | Whether the layer exists; off removes it from the rendered hierarchy | 1   |
| Position           | Point 3D           | `VEC3` subtype 1 (Point 3D)            | (0, 0, 0)              | Loop the Patch |            | Where the layer sits, in points from its Anchor point on the containing layer | 2   |
| Position Type      | Position Type      | `INTEGER` subtype 3 (Position Type)    | 0                      | Loop the Patch |            | Whether a parent with layout places the layer or its own Position does: 0 Relative, 1 Absolute | 30  |
| Anchor             | Anchor             | `VEC2` subtype 5 (Anchor)              | (0, 0)                 | Loop the Patch |            | The point on the layer, and on its container, that Position measures from | 14  |
| Size               | Size               | `DIMENSION_VEC2`                       | (auto, auto)           | Loop the Patch |            | Layer width and height; auto on an axis sizes it to fit the text | 3   |
| Opacity            | Progress           | `FLOAT` subtype 6 (Progress)           | 1                      | Loop the Patch |            | Whole-layer transparency, held to 0–1 | 7   |
| Text               | Text               | `STRING`                               | `"Text"`               | Loop the Patch | Typography | The string to display | 12  |
| Font               | Font               | `UNSTRUCTURED` subtype 3 (Font)        | `"System-Regular"`     | Loop the Patch | Typography | Typeface for the text: a font name, or a variable font with axis values | 16  |
| Font Size          | Number             | `FLOAT`                                | 14                     | Loop the Patch | Typography | Text size in points | 17  |
| Text Attributes    |                    | `TEXT_ATTRIBUTES`                      | Empty                  | Loop the Patch |            | Hidden store of per-character styling made in the editor | 188 |
| Color              | Color              | `COLOR`                                | rgba(0, 0, 0, 1)       | Loop the Patch | Typography | Text fill color; accepts gradients | 11  |
| Background         | Color              | `COLOR`                                | rgba(0.5, 0.5, 0.5, 0) | Loop the Patch | Typography | Highlight color drawn behind the characters; fills the whole layer box instead when Color, Background or a drawn stroke's color is a gradient | 6   |
| Alignment          | Enum               | `INTEGER` subtype 2 (Enum)             | 0                      | Loop the Patch | Typography | Horizontal alignment of lines: 0 Left, 1 Center, 2 Right, 3 Justify | 183 |
| Vertical Alignment | Enum               | `INTEGER` subtype 2 (Enum)             | 0                      | Loop the Patch | Typography | Where the text block sits when the layer is taller than it: 0 Top, 1 Middle, 2 Bottom | 184 |
| Character Spacing  | Number             | `FLOAT` subtype 11 (Number)            | auto                   | Loop the Patch | Typography | Extra space between characters in points; auto leaves the font's spacing | 180 |
| Line Height        | Number             | `FLOAT`                                | auto                   | Loop the Patch | Typography | Fixed height of each line in points; auto (0) uses a height derived from the font | 181 |
| Paragraph Spacing  | Number             | `FLOAT`                                | auto                   | Loop the Patch | Typography | Extra space after each paragraph (line break), in points; never below 0 | 182 |
| Decoration         | Enum               | `INTEGER` subtype 2 (Enum)             | 0                      | Loop the Patch | Typography | Line drawn with the text: 0 None, 1 Underline - Single, 2 Underline - Double, 3 StrikeThrough - Single, 4 StrikeThrough - Double | 185 |
| Transform          | Enum               | `INTEGER` subtype 2 (Enum)             | 0                      | Loop the Patch | Typography | Letter case applied at display: 0 None, 1 Uppercase, 2 Lowercase, 3 Capitalize | 186 |
| Truncation         | Enum               | `INTEGER` subtype 2 (Enum)             | 0                      | Loop the Patch | Typography | What happens to text that does not fit: 0 None (wrap at words), 1 End (truncate the tail) | 191 |
| Style Override     |                    | `TEXT_ATTRIBUTES`                      | Empty                  | Loop the Patch | Typography | Text styles for character ranges, applied over everything else; only used while connected | 189 |
| Margin             | Edges              | `VEC4` subtype 12 (Edges)              | (0, 0, 0, 0)           | Loop the Patch | Layout     | Layout margin (top, right, bottom, left) when a parent with layout places the layer | 405 |
| Color              | Color              | `COLOR`                                | rgba(0, 0, 0, 1)       | Loop the Patch | Stroke     | Stroke color for the outline drawn around each character | 18  |
| Width              | Number             | `FLOAT` subtype 2 (Number)             | 0                      | Loop the Patch | Stroke     | Stroke width of the character outline; 0 draws no outline | 20  |
| Color              | Color (solid only) | `COLOR` subtype 1 (Color (solid only)) | rgba(0, 0, 0, 1)       | Loop the Patch | Shadow     | Shadow color | 160 |
| Opacity            | Progress           | `FLOAT` subtype 6 (Progress)           | 0                      | Loop the Patch | Shadow     | Shadow opacity, held to 0–1; 0 shows no shadow | 161 |
| Radius             | Number             | `FLOAT`                                | 1                      | Loop the Patch | Shadow     | Shadow blur radius, never below 0 | 163 |
| Offset             | Position           | `VEC2` subtype 1 (Position)            | (0, 0)                 | Loop the Patch | Shadow     | Shadow offset in points | 162 |
| Scale              | Point 3D           | `VEC3` subtype 6 (Point 3D)            | (1, auto, auto)        | Loop the Patch | Transform  | Scale factor per axis; a Y or Z left at auto follows X | 13  |
| Rotation           | Rotation 3D        | `VEC3` subtype 3 (Rotation 3D)         | (0, 0, 0)              | Loop the Patch | Transform  | Rotation around the X, Y and Z axes | 4   |
| Pivot              | Point 3D           | `VEC3` subtype 5 (Point 3D)            | (0.5, 0.5, 0)          | Loop the Patch | Transform  | The point that Rotation and Scale turn and grow around; defaults to the center | 5   |
| Blend Mode         | Enum               | `INTEGER` subtype 2 (Enum)             | 0                      | Loop the Patch | Filters    | How the layer blends with what is behind it: 0 Normal, 1 Darken, 2 Multiply, 3 Color Burn, 4 Lighten, 5 Screen, 6 Color Dodge, 7 Overlay, 8 Soft Light, 9 Hard Light, 10 Difference, 11 Exclusion, 12 Hue, 13 Saturation, 14 Color, 15 Luminosity, 16 Plus Lighter, 17 Plus Darker | 38  |
| Effects            | Layer Effects      | `LAYER_EFFECTS`                        | Empty                  | Loop the Patch | Filters    | Layer effects applied to the rendered layer | 39  |

## Port Notes

**Four layers of text styling.** What the text looks like is built from four sources, each one beating the one before it:

1. **The port values.** Font, Font Size, Color, Background, Character Spacing, Line Height, Paragraph Spacing, Decoration, Transform and the Stroke Color and Width style the whole string.
2. **Text Attributes** (hidden). In the editor, a change to Font, Font Size, Color, Background, Character Spacing, Line Height, Decoration, Transform, Stroke Color or Stroke Width is written both to the port and, for the selected character range, to this hidden port. Editing Text shifts the stored ranges to match the added or removed characters. That is how one Text Layer can show mixed styles, such as one bold word. Where a range sets a style, it wins over the port value; where it does not, the port value fills in.
3. **Connected ports.** When one of Font, Font Size, Color, Background, Character Spacing, Line Height, Paragraph Spacing, Decoration, Transform, Stroke Color or Stroke Width has a wire into it, its value is applied across the whole string, on top of any per-range styling from the editor. A typed-in value does not do this, but a connected one does.
4. **Style Override**, when connected, is merged last, so its ranges win over all of the above. Disconnected, it is ignored, and deleting its wire does not leave its value behind on the port.

The exception is on Mac and iOS: there, Line Height, Paragraph Spacing and Transform from the ports are always applied to the whole string, over any per-range value, including Style Override's.

Alignment, Vertical Alignment and Truncation always apply to the whole layer and can't be styled per range.

**Auto values.** Character Spacing's auto is the value −10000: at exactly that value no spacing is added. Line Height and Paragraph Spacing use 0 as auto, and values below 0 are raised to 0 when read. Scale's Y and Z use −10000 as auto, which makes them copy X.

**Bounds that are enforced.** Opacity and Shadow Opacity are clamped to 0–1, Line Height, Paragraph Spacing and Shadow Radius to at least 0, all when the value is read. Font Size, Character Spacing, Stroke Width and Shadow Offset have no bound.

**Layout.** Position Type, Anchor and Position follow the usual layer rules: Relative hands placement to a parent with layout, and outside such a parent the layer is always placed by its own Anchor and Position. Margin is only applied while a parent with layout places the layer with Relative; otherwise it is cleared.

## How It Works

The patch computes nothing and has no outputs. Each frame the renderer reads its inputs and draws a text layer from them.

**Auto sizing.** With Size at its default (auto, auto), the layer measures its text. An auto width allows unlimited width, so the text stays on one line except where the string contains line breaks. An auto height grows to fit every line. Set a fixed width with auto height to get wrapping text that grows downward. A width or height of 0 is also treated as auto. An empty Text still measures one line tall.

**Fixed sizes.** When both axes are fixed and the text is taller than the layer, lines that don't fit are cut off. At least one line is always laid out. Vertical Alignment only matters when the layer is taller than its text: Middle centers the text block and Bottom pushes it to the bottom edge. With Truncation set to End, line breaking uses tail truncation instead of word wrapping.

**Line Height.** At auto, each line uses a height derived from the font and size. A set value fixes every line to exactly that height. On Mac and iOS the first line keeps its position at the top of the layer, so a very large Line Height makes the layer grow from the bottom, and a very small one clips the bottom of the glyphs rather than the top.

**Font Size.** On Mac and iOS, sizes of 0 or below are raised to 0.001, so the text becomes too small to see rather than falling back to a system default.

**Color, Background and Stroke.** Text Color, Background and Stroke Color all accept gradients. When any of them is a gradient, the text is drawn through gradient layers instead of being drawn directly. With solid colors, Background is a highlight behind the characters, not a fill for the whole layer box. When Color, Background or the color of a drawn stroke is a gradient, Background fills the whole layer box instead, whether Background itself is a gradient or solid. The stroke outlines each character and keeps the fill. It only appears when Stroke Width is above 0.0001 and Stroke Color's alpha is above 0.01. A Text Layer never draws the rectangular border that other layers draw for their stroke.

**Shadow.** A shadow is drawn only when Shadow Opacity is above 0. On a text layer the shadow uses no precomputed outline, so it follows the drawn text.

**Transform** changes how the letters display, not the string itself: Uppercase turns "Hello" into "HELLO" on screen while Text still holds "Hello". Capitalize uppercases the first letter of each word.

**Loops.** A loop on any input creates one text layer per loop index, each reading its own item. Shorter loops repeat from the start. A loop of Enable values removes the copies whose value is off.

## Examples

- **Live counter label** - Connect a number converted to text into Text to show a score, price or timer that updates every frame
- **Wrapping body copy** - Give Size a fixed width and auto height so a paragraph wraps and the layer grows to fit it
- **Single-line title that truncates** - Fix both Width and Height and set Truncation to End so a long name is cut off at the end instead of wrapping
- **Highlighted keyword** - Connect a Text Style with a Range Start, Range Length and bold font into Style Override to emphasize one word
- **Gradient headline** - Set Color to a gradient for a headline filled with a color ramp
- **Outlined text** - Set Stroke Width above 0 and pick a contrasting Stroke Color to outline each letter over busy imagery
- **List of labels** - Feed a loop of strings into Text to create one Text Layer per item, then lay them out in a parent with layout

## Notes

- Related patches: Text Input is the editable version of this layer and shares many of its typography ports. Text Style builds styles for a character range for Style Override, and Text Style Builder merges several of them into one.
- On Android, the text renderer does not apply stroke, line height or paragraph spacing, and does not read Truncation. Those inputs only take effect on Mac and iOS.
- When the Z Index preference is on, a Z Index port follows Position Type. It is not part of the standard port list above.
- Character ranges in Text Attributes and Style Override count user-perceived characters, so an emoji made of several code points counts as one character.

## JavaScript

```javascript
// Effective style for one character range: later sources win per property.
function styleForRange(portValues, editorRange, connectedPorts, overrideRange) {
  const style = { ...portValues };                    // 1. port values (fallback)
  Object.assign(style, defined(editorRange));         // 2. hidden Text Attributes, from the editor
  Object.assign(style, defined(connectedPorts));      // 3. wired ports apply to the whole string
  if (overrideRange) Object.assign(style, defined(overrideRange)); // 4. Style Override, only if connected
  return style;
}
const defined = (o = {}) =>
  Object.fromEntries(Object.entries(o).filter(([, v]) => v !== undefined));

// Auto sizing: auto width = unlimited (no wrapping), auto height = fit every line.
function measure(textBlock, size) {
  const maxW = size.width === "auto" || size.width === 0 ? Infinity : size.width;
  const maxH = size.height === "auto" || size.height === 0 ? Infinity : size.height;
  const laidOut = textBlock.layout(maxW);             // wraps only if maxW is finite
  return {
    width: Math.min(maxW, Math.ceil(laidOut.width)),
    height: Math.min(maxH, Math.max(laidOut.height, laidOut.lineHeight)), // empty text = one line
  };
}
```

## Swift

```swift
import SwiftUI

// Text Layer with default ports ≈ a self-sizing SwiftUI Text.
struct TextLayer: View {
    var text = "Text"
    var fontName = "System-Regular"
    var fontSize: CGFloat = 14
    var color: Color = .black
    var alignment: TextAlignment = .leading
    var characterSpacing: CGFloat? = nil      // nil = auto
    var lineHeight: CGFloat? = nil            // nil = auto (font default)
    var truncateEnd = false
    var opacity: Double = 1

    var body: some View {
        Text(text)
            .font(.custom(fontName, size: max(0.001, fontSize)))
            .foregroundStyle(color)            // a gradient ShapeStyle also works
            .kerning(characterSpacing ?? 0)
            .multilineTextAlignment(alignment)
            .lineLimit(truncateEnd ? 1 : nil)
            .truncationMode(.tail)
            .fixedSize(horizontal: true, vertical: true) // auto width and height
            .opacity(min(max(opacity, 0), 1))
    }
}

// Mixed styles in one layer (Text Attributes / Style Override) ≈ AttributedString runs.
var styled = AttributedString("Hello world")
// styled[range].font = .boldSystemFont(ofSize: 14)
```

## Sample

```json
{
  "identifier": 271771744370082771,
  "builtin": "TEXT_LAYER",
  "prototype": "builtin.layer.text",
  "layerHierarchy": {"identifier": 0},
  "name": "Text Layer",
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
      "tag": 3,
      "name": "Size",
      "typeInfo": {"type": "DIMENSION_VEC2", "subtype": 0},
      "defaultValue": {"type": "DIMENSION_VEC2", "dimensionVec2Val": {
        "x": {"type": "AUTO", "value": 0.0},
        "y": {"type": "AUTO", "value": 0.0}
      }},
      "editorData": {"type": "MAP", "mapVal": []},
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
      "tag": 12,
      "name": "Text",
      "typeInfo": {"type": "STRING", "subtype": 0},
      "defaultValue": {"type": "STRING", "strVal": "Text"},
      "editorData": {
        "type": "MAP",
        "mapVal": [
          {"key": "category", "value": {"type": "STRING", "strVal": "Typography"}},
          {"key": "hasReference", "value": {"type": "BOOLEAN", "boolVal": true}},
          {"key": "referencePortTag", "value": {"type": "INTEGER", "intVal": 188}}
        ]
      },
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 16,
      "name": "Font",
      "typeInfo": {"type": "UNSTRUCTURED", "subtype": 3},
      "defaultValue": {"type": "UNSTRUCTURED", "unstructuredVal": {"type": "STRING", "strVal": "System-Regular"}},
      "editorData": {
        "type": "MAP",
        "mapVal": [
          {"key": "category", "value": {"type": "STRING", "strVal": "Typography"}},
          {"key": "hasReference", "value": {"type": "BOOLEAN", "boolVal": true}},
          {"key": "referencePortTag", "value": {"type": "INTEGER", "intVal": 188}}
        ]
      },
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 17,
      "name": "Font Size",
      "typeInfo": {"type": "FLOAT", "subtype": 0},
      "defaultValue": {"type": "FLOAT", "floatVal": 14.0},
      "editorData": {
        "type": "MAP",
        "mapVal": [
          {"key": "category", "value": {"type": "STRING", "strVal": "Typography"}},
          {"key": "hasReference", "value": {"type": "BOOLEAN", "boolVal": true}},
          {"key": "referencePortTag", "value": {"type": "INTEGER", "intVal": 188}}
        ]
      },
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 188,
      "name": "Text Attributes",
      "typeInfo": {"type": "TEXT_ATTRIBUTES", "subtype": 0},
      "defaultValue": {"type": "TEXT_ATTRIBUTES", "textAttributesVal": {"length": 0}},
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
      "tag": 11,
      "name": "Color",
      "typeInfo": {"type": "COLOR", "subtype": 0},
      "defaultValue": {"type": "COLOR", "gradientColorVal": {
        "gradientStops": [{"position": 0.0, "color": {"x": 0.0, "y": 0.0, "z": 0.0, "w": 1.0}}],
        "type": "NONE",
        "startPosition": {"x": 0.0, "y": 0.0},
        "endPosition": {"x": 1.0, "y": 1.0},
        "ratio": 1
      }},
      "editorData": {
        "type": "MAP",
        "mapVal": [
          {"key": "category", "value": {"type": "STRING", "strVal": "Typography"}},
          {"key": "hasReference", "value": {"type": "BOOLEAN", "boolVal": true}},
          {"key": "referencePortTag", "value": {"type": "INTEGER", "intVal": 188}}
        ]
      },
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 6,
      "name": "Background",
      "typeInfo": {"type": "COLOR", "subtype": 0},
      "defaultValue": {"type": "COLOR", "gradientColorVal": {
        "gradientStops": [{"position": 0.0, "color": {"x": 0.5, "y": 0.5, "z": 0.5, "w": 0.0}}],
        "type": "NONE",
        "startPosition": {"x": 0.0, "y": 0.0},
        "endPosition": {"x": 1.0, "y": 1.0},
        "ratio": 1
      }},
      "editorData": {
        "type": "MAP",
        "mapVal": [
          {"key": "category", "value": {"type": "STRING", "strVal": "Typography"}},
          {"key": "hasReference", "value": {"type": "BOOLEAN", "boolVal": true}},
          {"key": "referencePortTag", "value": {"type": "INTEGER", "intVal": 188}}
        ]
      },
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 183,
      "name": "Alignment",
      "typeInfo": {"type": "INTEGER", "subtype": 2},
      "defaultValue": {"type": "INTEGER", "intVal": 0},
      "editorData": {
        "type": "MAP",
        "mapVal": [
          {"key": "category", "value": {"type": "STRING", "strVal": "Typography"}},
          {"key": "enumOptions", "value": {"type": "ARRAY", "arrayVal": {"value": [
            {"type": "STRING", "strVal": "Left"},
            {"type": "STRING", "strVal": "Center"},
            {"type": "STRING", "strVal": "Right"},
            {"type": "STRING", "strVal": "Justify"}
          ]}}}
        ]
      },
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 184,
      "name": "Vertical Alignment",
      "typeInfo": {"type": "INTEGER", "subtype": 2},
      "defaultValue": {"type": "INTEGER", "intVal": 0},
      "editorData": {
        "type": "MAP",
        "mapVal": [
          {"key": "category", "value": {"type": "STRING", "strVal": "Typography"}},
          {"key": "enumOptions", "value": {"type": "ARRAY", "arrayVal": {"value": [
            {"type": "STRING", "strVal": "Top"},
            {"type": "STRING", "strVal": "Middle"},
            {"type": "STRING", "strVal": "Bottom"}
          ]}}}
        ]
      },
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 180,
      "name": "Character Spacing",
      "typeInfo": {
        "type": "FLOAT",
        "subtype": 11,
        "autoSentinelValue": {"type": "INTEGER", "intVal": -10000}
      },
      "defaultValue": {"type": "INTEGER", "intVal": -10000},
      "editorData": {
        "type": "MAP",
        "mapVal": [
          {"key": "category", "value": {"type": "STRING", "strVal": "Typography"}},
          {"key": "hasReference", "value": {"type": "BOOLEAN", "boolVal": true}},
          {"key": "referencePortTag", "value": {"type": "INTEGER", "intVal": 188}}
        ]
      },
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 181,
      "name": "Line Height",
      "typeInfo": {
        "type": "FLOAT",
        "subtype": 0,
        "minimumValue": {"type": "FLOAT", "floatVal": 0.0},
        "autoSentinelValue": {"type": "FLOAT", "floatVal": 0.0}
      },
      "defaultValue": {"type": "FLOAT", "floatVal": 0.0},
      "editorData": {
        "type": "MAP",
        "mapVal": [
          {"key": "category", "value": {"type": "STRING", "strVal": "Typography"}},
          {"key": "hasReference", "value": {"type": "BOOLEAN", "boolVal": true}},
          {"key": "referencePortTag", "value": {"type": "INTEGER", "intVal": 188}}
        ]
      },
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 182,
      "name": "Paragraph Spacing",
      "typeInfo": {
        "type": "FLOAT",
        "subtype": 0,
        "minimumValue": {"type": "FLOAT", "floatVal": 0.0},
        "autoSentinelValue": {"type": "FLOAT", "floatVal": 0.0}
      },
      "defaultValue": {"type": "FLOAT", "floatVal": 0.0},
      "editorData": {
        "type": "MAP",
        "mapVal": [
          {"key": "category", "value": {"type": "STRING", "strVal": "Typography"}}
        ]
      },
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 185,
      "name": "Decoration",
      "typeInfo": {"type": "INTEGER", "subtype": 2},
      "defaultValue": {"type": "INTEGER", "intVal": 0},
      "editorData": {
        "type": "MAP",
        "mapVal": [
          {"key": "category", "value": {"type": "STRING", "strVal": "Typography"}},
          {"key": "enumOptions", "value": {"type": "ARRAY", "arrayVal": {"value": [
            {"type": "STRING", "strVal": "None"},
            {"type": "STRING", "strVal": "Underline - Single"},
            {"type": "STRING", "strVal": "Underline - Double"},
            {"type": "STRING", "strVal": "StrikeThrough - Single"},
            {"type": "STRING", "strVal": "StrikeThrough - Double"}
          ]}}},
          {"key": "hasReference", "value": {"type": "BOOLEAN", "boolVal": true}},
          {"key": "referencePortTag", "value": {"type": "INTEGER", "intVal": 188}}
        ]
      },
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 186,
      "name": "Transform",
      "typeInfo": {"type": "INTEGER", "subtype": 2},
      "defaultValue": {"type": "INTEGER", "intVal": 0},
      "editorData": {
        "type": "MAP",
        "mapVal": [
          {"key": "category", "value": {"type": "STRING", "strVal": "Typography"}},
          {"key": "enumOptions", "value": {"type": "ARRAY", "arrayVal": {"value": [
            {"type": "STRING", "strVal": "None"},
            {"type": "STRING", "strVal": "Uppercase"},
            {"type": "STRING", "strVal": "Lowercase"},
            {"type": "STRING", "strVal": "Capitalize"}
          ]}}},
          {"key": "hasReference", "value": {"type": "BOOLEAN", "boolVal": true}},
          {"key": "referencePortTag", "value": {"type": "INTEGER", "intVal": 188}}
        ]
      },
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 191,
      "name": "Truncation",
      "typeInfo": {"type": "INTEGER", "subtype": 2},
      "defaultValue": {"type": "INTEGER", "intVal": 0},
      "editorData": {
        "type": "MAP",
        "mapVal": [
          {"key": "category", "value": {"type": "STRING", "strVal": "Typography"}},
          {"key": "enumOptions", "value": {"type": "ARRAY", "arrayVal": {"value": [
            {"type": "STRING", "strVal": "None"},
            {"type": "STRING", "strVal": "End"}
          ]}}}
        ]
      },
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 189,
      "name": "Style Override",
      "typeInfo": {"type": "TEXT_ATTRIBUTES", "subtype": 0},
      "defaultValue": {"type": "TEXT_ATTRIBUTES", "textAttributesVal": {"length": 0}},
      "editorData": {
        "type": "MAP",
        "mapVal": [
          {"key": "category", "value": {"type": "STRING", "strVal": "Typography"}},
          {"key": "doNotCopyValueAcrossDeletedConnection", "value": {"type": "BOOLEAN", "boolVal": true}}
        ]
      },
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
      "defaultValue": {"type": "COLOR", "gradientColorVal": {
        "gradientStops": [{"position": 0.0, "color": {"x": 0.0, "y": 0.0, "z": 0.0, "w": 1.0}}],
        "type": "NONE",
        "startPosition": {"x": 0.0, "y": 0.0},
        "endPosition": {"x": 1.0, "y": 1.0},
        "ratio": 1
      }},
      "editorData": {
        "type": "MAP",
        "mapVal": [
          {"key": "category", "value": {"type": "STRING", "strVal": "Stroke"}},
          {"key": "hasReference", "value": {"type": "BOOLEAN", "boolVal": true}},
          {"key": "referencePortTag", "value": {"type": "INTEGER", "intVal": 188}}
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
          {"key": "category", "value": {"type": "STRING", "strVal": "Stroke"}},
          {"key": "hasReference", "value": {"type": "BOOLEAN", "boolVal": true}},
          {"key": "referencePortTag", "value": {"type": "INTEGER", "intVal": 188}}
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
      "defaultValue": {"type": "COLOR", "gradientColorVal": {
        "gradientStops": [{"position": 0.0, "color": {"x": 0.0, "y": 0.0, "z": 0.0, "w": 1.0}}],
        "type": "NONE",
        "startPosition": {"x": 0.0, "y": 0.0},
        "endPosition": {"x": 1.0, "y": 1.0},
        "ratio": 1
      }},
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
  "editorData": {
    "type": "MAP",
    "mapVal": [
      {
        "key": "libraryInfo",
        "value": {
          "type": "MAP",
          "mapVal": [
            {"key": "category", "value": {"type": "STRING", "strVal": "Basics"}}
          ]
        }
      }
    ]
  },
  "kind": "BUILTIN_INSTANCE",
  "componentReference": {"mainUUID": {}, "sourceUUID": {}, "versionUUID": {}}
}
```

## Schema

```json
{
  "$schema": "https://json-schema.org/draft/2020-12/schema",
  "title": "builtin.layer.text instance",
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
    "inputs"
  ],
  "properties": {
    "identifier": {
      "type": "integer"
    },
    "builtin": {
      "const": "TEXT_LAYER"
    },
    "prototype": {
      "const": "builtin.layer.text"
    },
    "name": {
      "type": "string",
      "default": "Text Layer"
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
                    "strVal": "Basics"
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
              "description": "Whether the layer exists; off removes it from the rendered hierarchy"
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
              "description": "Where the layer sits, in points from its Anchor point on the containing layer"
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
              "description": "Whether a parent with layout places the layer or its own Position does: 0 Relative, 1 Absolute"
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
              "const": "Anchor",
              "description": "The point on the layer, and on its container, that Position measures from"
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
              "const": "Size",
              "description": "Layer width and height; auto on an axis sizes it to fit the text"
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
              "const": "Opacity",
              "description": "Whole-layer transparency, held to 0\u20131"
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
              "const": "Text",
              "description": "The string to display"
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
              "const": 12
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
              "const": "Font",
              "description": "Typeface for the text: a font name, or a variable font with axis values"
            },
            "typeInfo": {
              "type": "object",
              "required": [
                "type",
                "subtype"
              ],
              "properties": {
                "type": {
                  "const": "UNSTRUCTURED"
                },
                "subtype": {
                  "const": 3
                }
              }
            },
            "tag": {
              "const": 16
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
              "const": "Font Size",
              "description": "Text size in points"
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
              "const": 17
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
              "const": "Text Attributes",
              "description": "Hidden store of per-character styling made in the editor"
            },
            "typeInfo": {
              "type": "object",
              "required": [
                "type"
              ],
              "properties": {
                "type": {
                  "const": "TEXT_ATTRIBUTES"
                },
                "subtype": {
                  "const": 0
                }
              }
            },
            "tag": {
              "const": 188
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
              "description": "Text fill color; accepts gradients"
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
              "const": 11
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
              "const": "Background",
              "description": "Highlight color drawn behind the characters; fills the whole layer box instead when Color, Background or a drawn stroke's color is a gradient"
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
              "const": 6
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
              "const": "Alignment",
              "description": "Horizontal alignment of lines: 0 Left, 1 Center, 2 Right, 3 Justify"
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
              "const": 183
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
              "const": "Vertical Alignment",
              "description": "Where the text block sits when the layer is taller than it: 0 Top, 1 Middle, 2 Bottom"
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
              "const": 184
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
              "const": "Character Spacing",
              "description": "Extra space between characters in points; auto leaves the font's spacing"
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
                  "const": 11
                }
              }
            },
            "tag": {
              "const": 180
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
              "const": "Line Height",
              "description": "Fixed height of each line in points; auto (0) uses a height derived from the font"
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
              "const": 181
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
              "const": "Paragraph Spacing",
              "description": "Extra space after each paragraph (line break), in points; never below 0"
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
              "const": 182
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
              "const": "Decoration",
              "description": "Line drawn with the text: 0 None, 1 Underline - Single, 2 Underline - Double, 3 StrikeThrough - Single, 4 StrikeThrough - Double"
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
              "const": 185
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
              "const": "Transform",
              "description": "Letter case applied at display: 0 None, 1 Uppercase, 2 Lowercase, 3 Capitalize"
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
              "const": 186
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
              "const": "Truncation",
              "description": "What happens to text that does not fit: 0 None (wrap at words), 1 End (truncate the tail)"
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
              "const": 191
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
              "const": "Style Override",
              "description": "Text styles for character ranges, applied over everything else; only used while connected"
            },
            "typeInfo": {
              "type": "object",
              "required": [
                "type"
              ],
              "properties": {
                "type": {
                  "const": "TEXT_ATTRIBUTES"
                },
                "subtype": {
                  "const": 0
                }
              }
            },
            "tag": {
              "const": 189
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
              "description": "Layout margin (top, right, bottom, left) when a parent with layout places the layer"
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
              "description": "Stroke color for the outline drawn around each character"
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
              "description": "Stroke width of the character outline; 0 draws no outline"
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
              "description": "Shadow opacity, held to 0\u20131; 0 shows no shadow"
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
              "description": "Shadow offset in points"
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
              "description": "Scale factor per axis; a Y or Z left at auto follows X"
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
              "description": "Rotation around the X, Y and Z axes"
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
              "description": "The point that Rotation and Scale turn and grow around; defaults to the center"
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
              "description": "How the layer blends with what is behind it: 0 Normal, 1 Darken, 2 Multiply, 3 Color Burn, 4 Lighten, 5 Screen, 6 Color Dodge, 7 Overlay, 8 Soft Light, 9 Hard Light, 10 Difference, 11 Exclusion, 12 Hue, 13 Saturation, 14 Color, 15 Luminosity, 16 Plus Lighter, 17 Plus Darker"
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
              "description": "Layer effects applied to the rendered layer"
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
      "minItems": 33
    },
    "outputs": {
      "type": "array"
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
