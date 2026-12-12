---
name: Text Input
prototype: builtin.layer.textInput
category: Other
layer: true
container: false
stateful: true
deviceFunction: true
component: false
variableType: false
keywords: [text input, text field, textfield, input field, keyboard, typing, form, search field, editable text, focus, return key, enter key]
aliases: []
shortcut: null
libraryTags: ["hidden"]
availableInComponentsOnly: false
---

## Short Description

An editable text field layer: focus it, read what the user types, and react to Return.

## Pseudocode

```
textInput(text, setText, beginEditing, endEditing, keyboard...) -> {text, editing, enterPressed}  // text follows the Text input only until Set Text or editing first changes it
```

## Description

Text Input is a layer that draws a single editable line of text and turns typing on the device into a Text output. Begin Editing and End Editing pulses focus and unfocus the field, opening the keyboard with the chosen type, appearance and spellcheck setting. Set Text replaces its contents. The Editing output reports focus, and Enter Pressed fires when Return is pressed.

## Ports

### Inputs

| Name               | Type               | typeInfo                               | Default            | Loop           | Category   | Description | Tag |
|--------------------|--------------------|----------------------------------------|--------------------|----------------|------------|-------------|-----|
| Enable             | Boolean            | `BOOLEAN`                              | true               | Loop the Patch |            | Whether the layer is drawn; turning it off doesn't stop editing | 1   |
| Position           | Point 3D           | `VEC3` subtype 1 (Point 3D)            | (0, 0, 0)          | Loop the Patch |            | Layer position, used when Position Type is Absolute | 2   |
| Position Type      | Position Type      | `INTEGER` subtype 3 (Position Type)    | 0                  | Loop the Patch |            | Whether the containing layer's layout places this layer or its own Anchor and Position do: `0 Relative, 1 Absolute` | 30  |
| Size               | Size               | `DIMENSION_VEC2`                       | (300, 300)         | Loop the Patch |            | Width and height of the text box; an auto axis sizes to the text | 3   |
| Anchor             | Anchor             | `VEC2` subtype 5 (Anchor)              | (0, 0)             | Loop the Patch |            | Origin point on the layer and on its container, locked together | 14  |
| Text               | Text               | `STRING`                               | `"Text"`           | Loop the Patch | Typography | Starting text. It's followed live until Set Text, Begin Editing or typing first changes the text, and after that is only applied when Set Text fires | 12  |
| Font               | Font               | `UNSTRUCTURED` subtype 3 (Font)        | `"System-Regular"` | Loop the Patch | Typography | Typeface the text is drawn in; a font name, or a name with variable-font axis values | 16  |
| Font Size          | Number             | `FLOAT`                                | 14                 | Loop the Patch | Typography | Text size in points | 17  |
| Set Text           | Pulse              | `BOOLEAN` subtype 1 (Pulse)            | false              | Loop the Patch |            | Replaces the current text with the Text input, including in the field while it's being edited | 303 |
| Begin Editing      | Pulse              | `BOOLEAN` subtype 1 (Pulse)            | false              | Loop the Patch |            | Focuses this field so the keyboard opens and typing goes into it | 301 |
| End Editing        | Pulse              | `BOOLEAN` subtype 1 (Pulse)            | false              | Loop the Patch |            | Unfocuses this field if it's the one being edited | 302 |
| Keyboard Type      | Enum               | `INTEGER` subtype 2 (Enum)             | 0                  | Loop the Patch |            | Which keyboard opens when editing begins: `0 Default, 1 ASCII Only, 2 Numbers and Punctuation, 3 URL, 4 Number Pad, 5 Phone Pad, 6 Name or Phone, 7 Email Address, 8 Decimal Pad, 9 Twitter, 10 Web Search, 11 ASCII Numbers` | 304 |
| Color              | Color              | `COLOR`                                | rgba(1, 1, 1, 1)   | Loop the Patch | Typography | Text color, white by default | 11  |
| Opacity            | Progress           | `FLOAT` subtype 6 (Progress)           | 1                  | Loop the Patch |            | Layer opacity | 7   |
| Alignment          | Enum               | `INTEGER` subtype 2 (Enum)             | 0                  | Loop the Patch | Typography | Horizontal text alignment: `0 Left, 1 Center, 2 Right, 3 Justify` | 183 |
| Vertical Alignment | Enum               | `INTEGER` subtype 2 (Enum)             | 0                  | Loop the Patch | Typography | Vertical text placement in the box: `0 Top, 1 Middle, 2 Bottom` | 184 |
| Character Spacing  | Number             | `FLOAT` subtype 11 (Number)            | auto               | Loop the Patch | Typography | Extra space between characters; auto keeps the font's own spacing | 180 |
| Line Height        | Number             | `FLOAT`                                | auto               | Loop the Patch | Typography | Height of each line of text; auto by default | 181 |
| Paragraph Spacing  | Number             | `FLOAT`                                | auto               | Loop the Patch | Typography | Extra space after each paragraph; auto by default | 182 |
| Margin             | Edges              | `VEC4` subtype 12 (Edges)              | (0, 0, 0, 0)       | Loop the Patch | Layout     | Layout margin around the layer when a containing layout places it | 405 |
| Color              | Color (solid only) | `COLOR` subtype 1 (Color (solid only)) | rgba(0, 0, 0, 1)   | Loop the Patch | Shadow     | Shadow color | 160 |
| Opacity            | Progress           | `FLOAT` subtype 6 (Progress)           | 0                  | Loop the Patch | Shadow     | Shadow opacity; 0 by default, so no shadow shows | 161 |
| Radius             | Number             | `FLOAT`                                | 1                  | Loop the Patch | Shadow     | Shadow blur radius | 163 |
| Offset             | Position           | `VEC2` subtype 1 (Position)            | (0, 0)             | Loop the Patch | Shadow     | Shadow offset from the layer | 162 |
| Scale              | Point 3D           | `VEC3` subtype 6 (Point 3D)            | (1, auto, auto)    | Loop the Patch | Transform  | Transform scale; Y and Z follow X while left at auto | 13  |
| Rotation           | Rotation 3D        | `VEC3` subtype 3 (Rotation 3D)         | (0, 0, 0)          | Loop the Patch | Transform  | Transform rotation around X, Y and Z | 4   |
| Pivot              | Point 3D           | `VEC3` subtype 5 (Point 3D)            | (0.5, 0.5, 0)      | Loop the Patch | Transform  | Transform origin for rotation and scale | 5   |
| Blend Mode         | Enum               | `INTEGER` subtype 2 (Enum)             | 0                  | Loop the Patch | Filters    | How the layer blends with what's behind it: `0 Normal, 1 Darken, 2 Multiply, 3 Color Burn, 4 Lighten, 5 Screen, 6 Color Dodge, 7 Overlay, 8 Soft Light, 9 Hard Light, 10 Difference, 11 Exclusion, 12 Hue, 13 Saturation, 14 Color, 15 Luminosity, 16 Plus Lighter, 17 Plus Darker` | 38  |
| Effects            | Layer Effects      | `LAYER_EFFECTS`                        | Empty              | Loop the Patch | Filters    | Filter effects applied to the layer's content | 39  |
| Keyboard Theme     | Enum               | `INTEGER` subtype 2 (Enum)             | 0                  | Loop the Patch |            | Keyboard appearance when editing begins: `0 Default, 1 Light, 2 Dark` | 306 |
| Enable Spellcheck  | Boolean            | `BOOLEAN`                              | false              | Loop the Patch |            | Whether the editing field spell-checks typed text | 307 |

### Outputs

| Name          | Type    | typeInfo                    | Default | Category | Description | Tag  |
|---------------|---------|-----------------------------|---------|----------|-------------|------|
| Text          | Text    | `STRING`                    |         |          | The field's current text, which is also what the layer draws | 1001 |
| Editing       | Boolean | `BOOLEAN`                   |         |          | True while this field is the one being edited | 1000 |
| Enter Pressed | Pulse   | `BOOLEAN` subtype 1 (Pulse) |         |          | Fires for one frame when Return is pressed while editing | 1002 |

## Port Notes

**What the layer draws**: the drawn text always comes from the Text output, never directly from the Text input. The Text input only seeds the patch's own text, as described under How It Works.

**Pulses act when true on a frame their port changed**: Set Text, Begin Editing and End Editing act only on a frame where their value is true and that input port is marked as changed. For a single, non-looped pulse, holding it at true does nothing on later frames. In a loop, change is tracked for the whole port, not per item: when any item on the port changes, every item still at true acts again, and so does every new item when the loop grows.

**Keyboard settings apply when editing begins**: the device configures the keyboard from Keyboard Type, Keyboard Theme and Enable Spellcheck when a field begins editing, or when focus moves to it from another field. While the same field keeps editing, later updates to the device carry only text, so changing these inputs mid-edit doesn't reconfigure the open keyboard.

**Margin** only applies when Position Type is Relative and a containing layer's layout places this layer. This patch has no layout controls of its own.

## How It Works

**One text per field, kept between frames.** Each Text Input keeps its own text. While nothing has changed it yet, that text follows the Text input live, so retyping the Text input's value updates the field. The first Set Text, Begin Editing or accepted keystroke ends that link. After it, the Text input is ignored until Set Text fires again. For example, with Text = "Hello", the Text output reads "Hello". Pulse Begin Editing and type "!", and it reads "Hello!". Changing the Text input to "Bye" now changes nothing until Set Text fires.

**One field edits at a time.** The whole prototype has a single "currently editing" slot. Begin Editing claims it for this field: Editing turns true, and the device opens a keyboard with the chosen Keyboard Type, Keyboard Theme and spellcheck setting. The field's current text is placed in it. If another Text Input was editing, focus moves here and that field's Editing turns false. Begin Editing is ignored when this field is already editing, or when the editing slot already changed hands earlier in the same frame. So if two fields fire Begin Editing on the same frame, only the first one evaluated gets focus.

**Ending.** End Editing unfocuses the field only if it's the one editing; otherwise it does nothing. If Begin Editing and End Editing fire on the same frame, Begin is ignored, and the field ends editing if it was editing.

**Typing.** While a field is editing, each change typed on the device comes back and replaces the field's text, and the Text output follows. A typed update is accepted only if it's newer than the field's last text change. That way a Set Text isn't overwritten by an older keystroke that arrives later. On a frame where Set Text fires during editing, the new text is pushed into the device field and typed input for that frame is dropped.

**Return key.** Pressing Return while editing fires Enter Pressed for exactly one frame; the patch schedules the next frame to turn it off. The text doesn't change on that frame, and Return doesn't end editing or insert a line break. End it yourself with End Editing, for example by wiring Enter Pressed to End Editing.

**In the viewers.** In the Mac editor's viewer, Begin Editing shows an on-screen fake keyboard styled by Keyboard Type and Keyboard Theme. Typing goes into a hidden text view; only typing and backward deletion are accepted, and cursor-movement keys are swallowed. In the iOS Viewer, Begin Editing focuses a nearly invisible single-line system text field. The real keyboard opens with the chosen type, appearance and spellcheck setting, and autocorrect is off. In both, the visible text is the layer itself.

**Enable.** Turning Enable off removes the layer from what's drawn, but editing state isn't touched. A field that was editing keeps Editing true and keeps receiving typed text until End Editing or another field takes focus.

**Loops.** Every input loops the patch. Each loop item is its own drawn text field with its own text and its own editing identity. Each of the three outputs is one loop as long as the loop count. Only one item across the whole prototype can be editing at a time.

**Secondary evaluations.** When the patch runs in one of the engine's evaluators other than the main one, it never edits. Text mirrors the Text input, and Editing and Enter Pressed stay false.

**Starting over.** Restarting the prototype clears the editing slot, so no field is editing afterwards.

## Examples

- **Search bar** - Pulse Begin Editing when a search pill is tapped, feed the Text output into a filter, and end editing on Enter Pressed
- **Login form** - Two Text Inputs for email and password, with Keyboard Type set to Email Address on the first. Enter Pressed on the first fires Begin Editing on the second
- **Comment composer** - Show a send button only while Editing is true, and clear the field with Set Text when it's tapped
- **PIN or code entry** - Keyboard Type Number Pad, with the Text output's length driving filled dots
- **Prefilled field** - Wire saved text into Text so the field starts with it, then let the user edit freely
- **Dismiss on outside tap** - Wire a tap on the background to End Editing so the keyboard goes away
- **Dark-mode keyboard** - Set Keyboard Theme to Dark to match a dark prototype

## Notes

- The patch carries the `hidden` library tag, which keeps it out of the patch picker.
- Text Color defaults to white, so on a white background the text is invisible until Color is changed.
- The field is drawn by the same renderer as Text Layer. It has a reduced set of Text Layer's text controls (no Background, Text Decoration, Text Transform, Truncation, Style Override or Stroke ports).
- Text Input Info reports whether any field is editing and the open keyboard's type. Keyboard Info reports the keyboard's type, appearance, height and slide-in progress.
- When the engine's Z Index preference is on, the patch also gets a Z Index input after Position Type. The ports above reflect the preference off.

## JavaScript

```javascript
// One field's state, kept across frames. `status` is shared by all fields:
// only one layer path can be editing at a time.
const status = { editingPath: null, changedFrame: 0 };

function evaluate(field, inputs, frame, deviceUpdate) {
  const s = field.state;
  if (inputs.setText.fired || !s.touched) { s.text = inputs.text; s.updated = frame; }
  if (inputs.setText.fired) s.touched = true;

  let editing = status.editingPath === field.path;
  let enterPressed = false;

  if (inputs.beginEditing.fired && !inputs.endEditing.fired) {
    if (!editing && status.changedFrame < frame) {
      editing = true; s.touched = true; s.updated = frame;
      claim(field.path, frame);               // device opens keyboard with s.text
    }
  } else if (editing && inputs.endEditing.fired) {
    release(frame); editing = false;          // device dismisses keyboard
  } else if (editing) {
    if (inputs.setText.fired) {
      pushTextToDevice(s.text);               // ignore typing this frame
    } else if (deviceUpdate?.path === field.path && deviceUpdate.frame > s.updated) {
      enterPressed = deviceUpdate.enterPressed;
      if (!enterPressed) s.text = deviceUpdate.text;   // Return: text unchanged
      s.updated = frame; s.touched = true;
    }
  }
  return { text: s.text, editing, enterPressed };      // the layer draws `text`
}

function claim(path, frame) { if (status.editingPath !== path) status.changedFrame = frame; status.editingPath = path; }
function release(frame) { if (status.editingPath !== null) status.changedFrame = frame; status.editingPath = null; }
```

## Swift

```swift
import SwiftUI

struct TextInputLayer: View {
    @State private var text = "Text"         // Text output
    @FocusState private var editing: Bool    // Editing output: Begin/End Editing set it
    var onEnterPressed: () -> Void = {}      // Enter Pressed

    var body: some View {
        TextField("", text: $text)           // single line, like the viewer's field
            .focused($editing)
            .keyboardType(.emailAddress)     // Keyboard Type
            .autocorrectionDisabled(true)    // the iOS Viewer turns autocorrect off
            .foregroundStyle(.white)         // Color defaults to white
            .font(.system(size: 14))         // Font Size
            .onSubmit {                      // Return fires Enter Pressed...
                onEnterPressed()
                editing = true               // ...and does not end editing
            }
    }

    func setText(_ newText: String) { text = newText }  // Set Text pulse
}
```

## Sample

```json
{
  "identifier": 7730734197548084304,
  "builtin": "TEXT_INPUT_LAYER",
  "prototype": "builtin.layer.textInput",
  "layerHierarchy": {"identifier": 0},
  "name": "Text Input",
  "inputs": [
    {
      "identifier": 0, "tag": 1, "name": "Enable",
      "typeInfo": {"type": "BOOLEAN", "subtype": 0},
      "defaultValue": {"type": "BOOLEAN", "boolVal": true},
      "editorData": {"type": "MAP", "mapVal": []},
      "loopBehavior": "Default", "virtualPortID": 0
    },
    {
      "identifier": 0, "tag": 2, "name": "Position",
      "typeInfo": {"type": "VEC3", "subtype": 1},
      "defaultValue": {"type": "VEC3", "float3Val": {"x": 0.0, "y": 0.0, "z": 0.0}},
      "editorData": {"type": "MAP", "mapVal": []},
      "loopBehavior": "Default", "virtualPortID": 0
    },
    {
      "identifier": 0, "tag": 30, "name": "Position Type",
      "typeInfo": {"type": "INTEGER", "subtype": 3},
      "defaultValue": {"type": "INTEGER", "intVal": 0},
      "editorData": {"type": "MAP", "mapVal": [
        {"key": "enumOptions", "value": {"type": "ARRAY", "arrayVal": {"value": [
          {"type": "STRING", "strVal": "Relative"},
          {"type": "STRING", "strVal": "Absolute"}
        ]}}},
        {"key": "hiddenName", "value": {"type": "BOOLEAN", "boolVal": true}}
      ]},
      "loopBehavior": "Default", "virtualPortID": 0
    },
    {
      "identifier": 0, "tag": 3, "name": "Size",
      "typeInfo": {"type": "DIMENSION_VEC2", "subtype": 0},
      "defaultValue": {"type": "DIMENSION_VEC2", "dimensionVec2Val": {"x": {"type": "FIXED", "value": 300.0}, "y": {"type": "FIXED", "value": 300.0}}},
      "editorData": {"type": "MAP", "mapVal": []},
      "loopBehavior": "Default", "virtualPortID": 0
    },
    {
      "identifier": 0, "tag": 14, "name": "Anchor",
      "typeInfo": {"type": "VEC2", "subtype": 5},
      "defaultValue": {"type": "VEC2", "float2Val": {"x": 0.0, "y": 0.0}},
      "editorData": {"type": "MAP", "mapVal": []},
      "loopBehavior": "Default", "virtualPortID": 0
    },
    {
      "identifier": 0, "tag": 12, "name": "Text",
      "typeInfo": {"type": "STRING", "subtype": 0},
      "defaultValue": {"type": "STRING", "strVal": "Text"},
      "editorData": {"type": "MAP", "mapVal": [{"key": "category", "value": {"type": "STRING", "strVal": "Typography"}}]},
      "loopBehavior": "Default", "virtualPortID": 0
    },
    {
      "identifier": 0, "tag": 16, "name": "Font",
      "typeInfo": {"type": "UNSTRUCTURED", "subtype": 3},
      "defaultValue": {"type": "UNSTRUCTURED", "unstructuredVal": {"type": "STRING", "strVal": "System-Regular"}},
      "editorData": {"type": "MAP", "mapVal": [{"key": "category", "value": {"type": "STRING", "strVal": "Typography"}}]},
      "loopBehavior": "Default", "virtualPortID": 0
    },
    {
      "identifier": 0, "tag": 17, "name": "Font Size",
      "typeInfo": {"type": "FLOAT", "subtype": 0},
      "defaultValue": {"type": "FLOAT", "floatVal": 14.0},
      "editorData": {"type": "MAP", "mapVal": [{"key": "category", "value": {"type": "STRING", "strVal": "Typography"}}]},
      "loopBehavior": "Default", "virtualPortID": 0
    },
    {
      "identifier": 0, "tag": 303, "name": "Set Text",
      "typeInfo": {"type": "BOOLEAN", "subtype": 1},
      "defaultValue": {"type": "FLOAT", "floatVal": 0.0},
      "editorData": {"type": "MAP", "mapVal": []},
      "loopBehavior": "Default", "virtualPortID": 0
    },
    {
      "identifier": 0, "tag": 301, "name": "Begin Editing",
      "typeInfo": {"type": "BOOLEAN", "subtype": 1},
      "defaultValue": {"type": "FLOAT", "floatVal": 0.0},
      "editorData": {"type": "MAP", "mapVal": []},
      "loopBehavior": "Default", "virtualPortID": 0
    },
    {
      "identifier": 0, "tag": 302, "name": "End Editing",
      "typeInfo": {"type": "BOOLEAN", "subtype": 1},
      "defaultValue": {"type": "FLOAT", "floatVal": 0.0},
      "editorData": {"type": "MAP", "mapVal": []},
      "loopBehavior": "Default", "virtualPortID": 0
    },
    {
      "identifier": 0, "tag": 304, "name": "Keyboard Type",
      "typeInfo": {"type": "INTEGER", "subtype": 2},
      "defaultValue": {"type": "FLOAT", "floatVal": 0.0},
      "editorData": {"type": "MAP", "mapVal": [
        {"key": "enumOptions", "value": {"type": "ARRAY", "arrayVal": {"value": [
          {"type": "STRING", "strVal": "Default"},
          {"type": "STRING", "strVal": "ASCII Only"},
          {"type": "STRING", "strVal": "Numbers and Punctuation"},
          {"type": "STRING", "strVal": "URL"},
          {"type": "STRING", "strVal": "Number Pad"},
          {"type": "STRING", "strVal": "Phone Pad"},
          {"type": "STRING", "strVal": "Name or Phone"},
          {"type": "STRING", "strVal": "Email Address"},
          {"type": "STRING", "strVal": "Decimal Pad"},
          {"type": "STRING", "strVal": "Twitter"},
          {"type": "STRING", "strVal": "Web Search"},
          {"type": "STRING", "strVal": "ASCII Numbers"}
        ]}}}
      ]},
      "loopBehavior": "Default", "virtualPortID": 0
    },
    {
      "identifier": 0, "tag": 11, "name": "Color",
      "typeInfo": {"type": "COLOR", "subtype": 0},
      "defaultValue": {"type": "COLOR", "gradientColorVal": {
        "gradientStops": [{"position": 0.0, "color": {"x": 1.0, "y": 1.0, "z": 1.0, "w": 1.0}}],
        "type": "NONE",
        "startPosition": {"x": 0.0, "y": 0.0},
        "endPosition": {"x": 1.0, "y": 1.0},
        "ratio": 1
      }},
      "editorData": {"type": "MAP", "mapVal": [{"key": "category", "value": {"type": "STRING", "strVal": "Typography"}}]},
      "loopBehavior": "Default", "virtualPortID": 0
    },
    {
      "identifier": 0, "tag": 7, "name": "Opacity",
      "typeInfo": {"type": "FLOAT", "subtype": 6, "minimumValue": {"type": "FLOAT", "floatVal": 0.0}, "maximumValue": {"type": "FLOAT", "floatVal": 1.0}},
      "defaultValue": {"type": "FLOAT", "floatVal": 1.0},
      "editorData": {"type": "MAP", "mapVal": []},
      "loopBehavior": "Default", "virtualPortID": 0
    },
    {
      "identifier": 0, "tag": 183, "name": "Alignment",
      "typeInfo": {"type": "INTEGER", "subtype": 2},
      "defaultValue": {"type": "INTEGER", "intVal": 0},
      "editorData": {"type": "MAP", "mapVal": [
        {"key": "category", "value": {"type": "STRING", "strVal": "Typography"}},
        {"key": "enumOptions", "value": {"type": "ARRAY", "arrayVal": {"value": [
          {"type": "STRING", "strVal": "Left"},
          {"type": "STRING", "strVal": "Center"},
          {"type": "STRING", "strVal": "Right"},
          {"type": "STRING", "strVal": "Justify"}
        ]}}}
      ]},
      "loopBehavior": "Default", "virtualPortID": 0
    },
    {
      "identifier": 0, "tag": 184, "name": "Vertical Alignment",
      "typeInfo": {"type": "INTEGER", "subtype": 2},
      "defaultValue": {"type": "INTEGER", "intVal": 0},
      "editorData": {"type": "MAP", "mapVal": [
        {"key": "category", "value": {"type": "STRING", "strVal": "Typography"}},
        {"key": "enumOptions", "value": {"type": "ARRAY", "arrayVal": {"value": [
          {"type": "STRING", "strVal": "Top"},
          {"type": "STRING", "strVal": "Middle"},
          {"type": "STRING", "strVal": "Bottom"}
        ]}}}
      ]},
      "loopBehavior": "Default", "virtualPortID": 0
    },
    {
      "identifier": 0, "tag": 180, "name": "Character Spacing",
      "typeInfo": {"type": "FLOAT", "subtype": 11, "autoSentinelValue": {"type": "INTEGER", "intVal": -10000}},
      "defaultValue": {"type": "INTEGER", "intVal": -10000},
      "editorData": {"type": "MAP", "mapVal": [{"key": "category", "value": {"type": "STRING", "strVal": "Typography"}}]},
      "loopBehavior": "Default", "virtualPortID": 0
    },
    {
      "identifier": 0, "tag": 181, "name": "Line Height",
      "typeInfo": {"type": "FLOAT", "subtype": 0, "minimumValue": {"type": "FLOAT", "floatVal": 0.0}, "autoSentinelValue": {"type": "FLOAT", "floatVal": 0.0}},
      "defaultValue": {"type": "FLOAT", "floatVal": 0.0},
      "editorData": {"type": "MAP", "mapVal": [{"key": "category", "value": {"type": "STRING", "strVal": "Typography"}}]},
      "loopBehavior": "Default", "virtualPortID": 0
    },
    {
      "identifier": 0, "tag": 182, "name": "Paragraph Spacing",
      "typeInfo": {"type": "FLOAT", "subtype": 0, "minimumValue": {"type": "FLOAT", "floatVal": 0.0}, "autoSentinelValue": {"type": "FLOAT", "floatVal": 0.0}},
      "defaultValue": {"type": "FLOAT", "floatVal": 0.0},
      "editorData": {"type": "MAP", "mapVal": [{"key": "category", "value": {"type": "STRING", "strVal": "Typography"}}]},
      "loopBehavior": "Default", "virtualPortID": 0
    },
    {
      "identifier": 0, "tag": 405, "name": "Margin",
      "typeInfo": {"type": "VEC4", "subtype": 12},
      "defaultValue": {"type": "VEC4", "float4Val": {"x": 0.0, "y": 0.0, "z": 0.0, "w": 0.0}},
      "editorData": {"type": "MAP", "mapVal": [{"key": "category", "value": {"type": "STRING", "strVal": "Layout"}}]},
      "loopBehavior": "Default", "virtualPortID": 0
    },
    {
      "identifier": 0, "tag": 160, "name": "Color",
      "typeInfo": {"type": "COLOR", "subtype": 1},
      "defaultValue": {"type": "COLOR", "gradientColorVal": {
        "gradientStops": [{"position": 0.0, "color": {"x": 0.0, "y": 0.0, "z": 0.0, "w": 1.0}}],
        "type": "NONE",
        "startPosition": {"x": 0.0, "y": 0.0},
        "endPosition": {"x": 1.0, "y": 1.0},
        "ratio": 1
      }},
      "editorData": {"type": "MAP", "mapVal": [{"key": "category", "value": {"type": "STRING", "strVal": "Shadow"}}]},
      "loopBehavior": "Default", "virtualPortID": 0
    },
    {
      "identifier": 0, "tag": 161, "name": "Opacity",
      "typeInfo": {"type": "FLOAT", "subtype": 6, "minimumValue": {"type": "FLOAT", "floatVal": 0.0}, "maximumValue": {"type": "FLOAT", "floatVal": 1.0}},
      "defaultValue": {"type": "INTEGER", "intVal": 0},
      "editorData": {"type": "MAP", "mapVal": [{"key": "category", "value": {"type": "STRING", "strVal": "Shadow"}}]},
      "loopBehavior": "Default", "virtualPortID": 0
    },
    {
      "identifier": 0, "tag": 163, "name": "Radius",
      "typeInfo": {"type": "FLOAT", "subtype": 0, "minimumValue": {"type": "INTEGER", "intVal": 0}},
      "defaultValue": {"type": "INTEGER", "intVal": 1},
      "editorData": {"type": "MAP", "mapVal": [{"key": "category", "value": {"type": "STRING", "strVal": "Shadow"}}]},
      "loopBehavior": "Default", "virtualPortID": 0
    },
    {
      "identifier": 0, "tag": 162, "name": "Offset",
      "typeInfo": {"type": "VEC2", "subtype": 1},
      "defaultValue": {"type": "VEC2", "float2Val": {"x": 0.0, "y": 0.0}},
      "editorData": {"type": "MAP", "mapVal": [{"key": "category", "value": {"type": "STRING", "strVal": "Shadow"}}]},
      "loopBehavior": "Default", "virtualPortID": 0
    },
    {
      "identifier": 0, "tag": 13, "name": "Scale",
      "typeInfo": {"type": "VEC3", "subtype": 6, "autoSentinelValue": {"type": "INTEGER", "intVal": -10000}, "dependencyVector": [0, 0, 0]},
      "defaultValue": {"type": "VEC3", "float3Val": {"x": 1.0, "y": -10000.0, "z": -10000.0}},
      "editorData": {"type": "MAP", "mapVal": [{"key": "category", "value": {"type": "STRING", "strVal": "Transform"}}]},
      "loopBehavior": "Default", "virtualPortID": 0
    },
    {
      "identifier": 0, "tag": 4, "name": "Rotation",
      "typeInfo": {"type": "VEC3", "subtype": 3},
      "defaultValue": {"type": "VEC3", "float3Val": {"x": 0.0, "y": 0.0, "z": 0.0}},
      "editorData": {"type": "MAP", "mapVal": [{"key": "category", "value": {"type": "STRING", "strVal": "Transform"}}]},
      "loopBehavior": "Default", "virtualPortID": 0
    },
    {
      "identifier": 0, "tag": 5, "name": "Pivot",
      "typeInfo": {"type": "VEC3", "subtype": 5},
      "defaultValue": {"type": "VEC3", "float3Val": {"x": 0.5, "y": 0.5, "z": 0.0}},
      "editorData": {"type": "MAP", "mapVal": [{"key": "category", "value": {"type": "STRING", "strVal": "Transform"}}]},
      "loopBehavior": "Default", "virtualPortID": 0
    },
    {
      "identifier": 0, "tag": 38, "name": "Blend Mode",
      "typeInfo": {"type": "INTEGER", "subtype": 2},
      "defaultValue": {"type": "INTEGER", "intVal": 0},
      "editorData": {"type": "MAP", "mapVal": [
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
      ]},
      "loopBehavior": "Default", "virtualPortID": 0
    },
    {
      "identifier": 0, "tag": 39, "name": "Effects",
      "typeInfo": {"type": "LAYER_EFFECTS", "subtype": 0},
      "defaultValue": {"type": "LAYER_EFFECTS", "layerEffectsVal": {}},
      "editorData": {"type": "MAP", "mapVal": [{"key": "category", "value": {"type": "STRING", "strVal": "Filters"}}]},
      "loopBehavior": "Default", "virtualPortID": 0
    },
    {
      "identifier": 0, "tag": 306, "name": "Keyboard Theme",
      "typeInfo": {"type": "INTEGER", "subtype": 2},
      "defaultValue": {"type": "INTEGER", "intVal": 0},
      "editorData": {"type": "MAP", "mapVal": [
        {"key": "enumOptions", "value": {"type": "ARRAY", "arrayVal": {"value": [
          {"type": "STRING", "strVal": "Default"},
          {"type": "STRING", "strVal": "Light"},
          {"type": "STRING", "strVal": "Dark"}
        ]}}}
      ]},
      "loopBehavior": "Default", "virtualPortID": 0
    },
    {
      "identifier": 0, "tag": 307, "name": "Enable Spellcheck",
      "typeInfo": {"type": "BOOLEAN", "subtype": 0},
      "defaultValue": {"type": "BOOLEAN", "boolVal": false},
      "editorData": {"type": "MAP", "mapVal": []},
      "loopBehavior": "Default", "virtualPortID": 0
    }
  ],
  "outputs": [
    {
      "identifier": 0, "tag": 1001, "name": "Text",
      "typeInfo": {"type": "STRING", "subtype": 0},
      "defaultValue": {"type": "FLOAT", "floatVal": 0.0},
      "editorData": {"type": "MAP", "mapVal": []},
      "loopBehavior": "Default", "virtualPortID": 0
    },
    {
      "identifier": 0, "tag": 1000, "name": "Editing",
      "typeInfo": {"type": "BOOLEAN", "subtype": 0},
      "defaultValue": {"type": "FLOAT", "floatVal": 0.0},
      "editorData": {"type": "MAP", "mapVal": []},
      "loopBehavior": "Default", "virtualPortID": 0
    },
    {
      "identifier": 0, "tag": 1002, "name": "Enter Pressed",
      "typeInfo": {"type": "BOOLEAN", "subtype": 1},
      "defaultValue": {"type": "FLOAT", "floatVal": 0.0},
      "editorData": {"type": "MAP", "mapVal": []},
      "loopBehavior": "Default", "virtualPortID": 0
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
            {"key": "category", "value": {"type": "STRING", "strVal": "Other"}},
            {"key": "tags", "value": {"type": "ARRAY", "arrayVal": {"value": [{"type": "STRING", "strVal": "hidden"}]}}}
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
  "title": "builtin.layer.textInput instance",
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
      "const": "TEXT_INPUT_LAYER"
    },
    "prototype": {
      "const": "builtin.layer.textInput"
    },
    "name": {
      "type": "string",
      "default": "Text Input"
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
                    "strVal": "Other"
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
                          "strVal": "hidden"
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
              "description": "Whether the layer is drawn; turning it off doesn't stop editing"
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
              "description": "Layer position, used when Position Type is Absolute"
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
              "description": "Whether the containing layer's layout places this layer or its own Anchor and Position do: `0 Relative, 1 Absolute`"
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
              "description": "Width and height of the text box; an auto axis sizes to the text"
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
              "description": "Origin point on the layer and on its container, locked together"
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
              "const": "Text",
              "description": "Starting text. It's followed live until Set Text, Begin Editing or typing first changes the text, and after that is only applied when Set Text fires"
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
              "description": "Typeface the text is drawn in; a font name, or a name with variable-font axis values"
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
              "const": "Set Text",
              "description": "Replaces the current text with the Text input, including in the field while it's being edited"
            },
            "typeInfo": {
              "type": "object",
              "required": [
                "type",
                "subtype"
              ],
              "properties": {
                "type": {
                  "const": "BOOLEAN"
                },
                "subtype": {
                  "const": 1
                }
              }
            },
            "tag": {
              "const": 303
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
              "const": "Begin Editing",
              "description": "Focuses this field so the keyboard opens and typing goes into it"
            },
            "typeInfo": {
              "type": "object",
              "required": [
                "type",
                "subtype"
              ],
              "properties": {
                "type": {
                  "const": "BOOLEAN"
                },
                "subtype": {
                  "const": 1
                }
              }
            },
            "tag": {
              "const": 301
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
              "const": "End Editing",
              "description": "Unfocuses this field if it's the one being edited"
            },
            "typeInfo": {
              "type": "object",
              "required": [
                "type",
                "subtype"
              ],
              "properties": {
                "type": {
                  "const": "BOOLEAN"
                },
                "subtype": {
                  "const": 1
                }
              }
            },
            "tag": {
              "const": 302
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
              "const": "Keyboard Type",
              "description": "Which keyboard opens when editing begins: `0 Default, 1 ASCII Only, 2 Numbers and Punctuation, 3 URL, 4 Number Pad, 5 Phone Pad, 6 Name or Phone, 7 Email Address, 8 Decimal Pad, 9 Twitter, 10 Web Search, 11 ASCII Numbers`"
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
              "const": 304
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
              "description": "Text color, white by default"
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
              "const": "Opacity",
              "description": "Layer opacity"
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
              "const": "Alignment",
              "description": "Horizontal text alignment: `0 Left, 1 Center, 2 Right, 3 Justify`"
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
              "description": "Vertical text placement in the box: `0 Top, 1 Middle, 2 Bottom`"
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
              "description": "Extra space between characters; auto keeps the font's own spacing"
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
              "description": "Height of each line of text; auto by default"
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
              "description": "Extra space after each paragraph; auto by default"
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
              "const": "Margin",
              "description": "Layout margin around the layer when a containing layout places it"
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
              "description": "Shadow opacity; 0 by default, so no shadow shows"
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
              "description": "Shadow blur radius"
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
              "description": "Transform scale; Y and Z follow X while left at auto"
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
              "description": "Transform origin for rotation and scale"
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
              "description": "How the layer blends with what's behind it: `0 Normal, 1 Darken, 2 Multiply, 3 Color Burn, 4 Lighten, 5 Screen, 6 Color Dodge, 7 Overlay, 8 Soft Light, 9 Hard Light, 10 Difference, 11 Exclusion, 12 Hue, 13 Saturation, 14 Color, 15 Luminosity, 16 Plus Lighter, 17 Plus Darker`"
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
              "const": "Keyboard Theme",
              "description": "Keyboard appearance when editing begins: `0 Default, 1 Light, 2 Dark`"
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
              "const": 306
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
              "const": "Enable Spellcheck",
              "description": "Whether the editing field spell-checks typed text"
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
              "const": 307
            }
          }
        }
      ],
      "minItems": 31
    },
    "outputs": {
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
              "const": "Text",
              "description": "The field's current text, which is also what the layer draws"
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
              "const": 1001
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
              "const": "Editing",
              "description": "True while this field is the one being edited"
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
              "const": 1000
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
              "const": "Enter Pressed",
              "description": "Fires for one frame when Return is pressed while editing"
            },
            "typeInfo": {
              "type": "object",
              "required": [
                "type",
                "subtype"
              ],
              "properties": {
                "type": {
                  "const": "BOOLEAN"
                },
                "subtype": {
                  "const": 1
                }
              }
            },
            "tag": {
              "const": 1002
            }
          }
        }
      ],
      "minItems": 3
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
