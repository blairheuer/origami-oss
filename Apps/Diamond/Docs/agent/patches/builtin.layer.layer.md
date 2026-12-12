---
name: Group
prototype: builtin.layer.layer
category: Basics
layer: true
container: true
stateful: false
deviceFunction: false
component: false
variableType: false
keywords: [group, container, layer group, wrapper, frame, card, view, div, stack, vstack, hstack, flexbox, auto layout, clip, mask, nest, hierarchy]
aliases: []
shortcut: null
libraryTags: []
availableInComponentsOnly: false
---

## Short Description

Wrap layers in a container to move, clip, style and auto-arrange them together.

## Pseudocode

```
group(children, frame, layout?, style...) -> one rendered container layer  // no outputs; with Layout on it stacks children like flexbox
```

## Description

Group is a container layer that holds other layers as its children and draws them inside its own frame. It can paint a background, rounded corners, a stroke and a shadow, and can clip, fade, transform, blend and filter everything inside it as one unit. With Layout on, it also arranges its children automatically in a vertical stack, horizontal stack or wrapping grid, with alignment, spacing and padding.

## Ports

### Inputs

| Name           | Type               | typeInfo                               | Default                | Loop           | Category  | Description | Tag |
|----------------|--------------------|----------------------------------------|------------------------|----------------|-----------|-------------|-----|
| Enable         | Boolean            | `BOOLEAN`                              | true                   | Loop the Patch |           | Shows the Group and its children; off removes them from the render | 1   |
| Position       | Point 3D           | `VEC3` subtype 1 (Point 3D)            | (0, 0, 0)              | Loop the Patch |           | Offset in points from the Anchor point; Z moves the Group toward or away from the viewer | 2   |
| Position Type  | Position Type      | `INTEGER` subtype 3 (Position Type)    | 0                      | Loop the Patch |           | `0 Relative, 1 Absolute`. Relative lets a parent's Layout place the Group; Absolute keeps its own Anchor and Position | 30  |
| Size           | Size               | `DIMENSION_VEC2`                       | (300, 300)             | Loop the Patch |           | Width and height: fixed points, a percentage of the parent, Grow, or Auto (hug the children, Layout on only) | 3   |
| Anchor         | Anchor             | `VEC2` subtype 5 (Anchor)              | (0, 0)                 | Loop the Patch |           | Point on the Group pinned to the same point on its parent, (0, 0) top-left to (1, 1) bottom-right | 14  |
| Clip Content   | Boolean            | `BOOLEAN`                              | true                   | Loop the Patch | Content   | Cuts off children where they extend past the Group's bounds | 28  |
| Stack          | Enum               | `INTEGER` subtype 2 (Enum)             | 0                      | Loop the Patch | Content   | `0 First On Top, 1 Last On Top`. Which end of the child list draws in front; layout order is unchanged | 41  |
| Background     | Color              | `COLOR`                                | rgba(0.5, 0.5, 0.5, 0) | Loop the Patch |           | Solid colour or gradient filling the Group behind its children | 6   |
| Opacity        | Progress           | `FLOAT` subtype 6 (Progress)           | 1                      | Loop the Patch |           | Transparency of the Group and everything inside it, 0 invisible to 1 opaque | 7   |
| Radius         | Corner Radius      | `VEC4` subtype 13 (Corner Radius)      | (0, auto, auto, auto)  | Loop the Patch |           | Corner radius in points: top-left, top-right, bottom-left, bottom-right; an auto corner copies another corner | 24  |
| Smoothing      | Boolean            | `BOOLEAN`                              | false                  | Loop the Patch |           | Draws continuous (smoothed) corners instead of circular arcs | 40  |
| Layout         | Boolean            | `BOOLEAN`                              | false                  | Loop the Patch | Layout    | Turns the Group into a layout container that arranges its children | 408 |
| Direction      | Enum               | `INTEGER` subtype 2 (Enum)             | 0                      | Loop the Patch | Layout    | `0 Vertical, 1 Horizontal, 2 Grid`. How Layout stacks the children; Grid is a horizontal row that wraps | 401 |
| Alignment      | Anchor             | `VEC2` subtype 5 (Anchor)              | (0, 0)                 | Loop the Patch | Layout    | Where Layout places the children inside the Group, (0, 0) top-left to (1, 1) bottom-right | 403 |
| Spacing        | Spacing            | `SPACING_VEC2`                         | (0, 0)                 | Loop the Patch | Layout    | Layout gap between children, X horizontal and Y vertical; can also be set to Between or Around | 407 |
| Padding        | Edges              | `VEC4` subtype 12 (Edges)              | (0, 0, 0, 0)           | Loop the Patch | Layout    | Layout inset between the Group's edges and its children: top, right, bottom, left | 406 |
| Margin         | Edges              | `VEC4` subtype 12 (Edges)              | (0, 0, 0, 0)           | Loop the Patch | Layout    | Space kept around this Group when a parent's Layout places it: top, right, bottom, left | 405 |
| Cap & Baseline | Boolean            | `BOOLEAN`                              | false                  | Loop the Patch | Layout    | Lays out auto-height text children by cap height and baseline instead of full line height | 417 |
| Color          | Color              | `COLOR`                                | rgba(0, 0, 0, 1)       | Loop the Patch | Stroke    | Stroke colour (solid or gradient) | 18  |
| Width          | Number             | `FLOAT` subtype 2 (Number)             | 0                      | Loop the Patch | Stroke    | Stroke thickness in points; 0 draws no stroke | 20  |
| Start          | Progress           | `FLOAT` subtype 6 (Progress)           | 0                      | Loop the Patch | Stroke    | Stroke start point along the outline, 0 to 1 | 21  |
| End            | Progress           | `FLOAT` subtype 6 (Progress)           | 1                      | Loop the Patch | Stroke    | Stroke end point along the outline, 0 to 1 | 22  |
| Line Cap       | Enum               | `INTEGER` subtype 2 (Enum)             | 0                      | Loop the Patch | Stroke    | `0 Butt, 1 Round, 2 Square`. Stroke end shape where the outline is cut by Start and End | 27  |
| Line Join      | Enum               | `INTEGER` subtype 2 (Enum)             | 0                      | Loop the Patch | Stroke    | `0 Miter, 1 Round, 2 Bevel`. Stroke corner shape | 34  |
| Position       | Enum               | `INTEGER` subtype 2 (Enum)             | 1                      | Loop the Patch | Stroke    | `0 Inside, 1 Center, 2 Outside`. Where the stroke sits relative to the Group's edge | 29  |
| Color          | Color (solid only) | `COLOR` subtype 1 (Color (solid only)) | rgba(0, 0, 0, 1)       | Loop the Patch | Shadow    | Shadow colour | 160 |
| Opacity        | Progress           | `FLOAT` subtype 6 (Progress)           | 0                      | Loop the Patch | Shadow    | Shadow strength; 0 means no shadow | 161 |
| Radius         | Number             | `FLOAT`                                | 1                      | Loop the Patch | Shadow    | Shadow blur radius | 163 |
| Offset         | Position           | `VEC2` subtype 1 (Position)            | (0, 0)                 | Loop the Patch | Shadow    | Shadow shift in points, X right and Y down | 162 |
| Scale          | Point 3D           | `VEC3` subtype 6 (Point 3D)            | (1, auto, auto)        | Loop the Patch | Transform | Transform scale factor on X, Y and Z around the Pivot; auto Y and Z copy X | 13  |
| Rotation       | Rotation 3D        | `VEC3` subtype 3 (Rotation 3D)         | (0, 0, 0)              | Loop the Patch | Transform | Transform rotation in degrees around the X, Y and Z axes, about the Pivot | 4   |
| Pivot          | Point 3D           | `VEC3` subtype 5 (Point 3D)            | (0.5, 0.5, 0)          | Loop the Patch | Transform | Transform origin for Scale and Rotation, (0.5, 0.5) is the centre | 5   |
| Blend Mode     | Enum               | `INTEGER` subtype 2 (Enum)             | 0                      | Loop the Patch | Filters   | `0 Normal, 1 Darken, 2 Multiply, 3 Color Burn, 4 Lighten, 5 Screen, 6 Color Dodge, 7 Overlay, 8 Soft Light, 9 Hard Light, 10 Difference, 11 Exclusion, 12 Hue, 13 Saturation, 14 Color, 15 Luminosity, 16 Plus Lighter, 17 Plus Darker`. How the Group composites onto what is behind it | 38  |
| Effects        | Layer Effects      | `LAYER_EFFECTS`                        | Empty                  | Loop the Patch | Filters   | Filters applied to the Group, e.g. blur, hue rotation, saturation, brightness, contrast, invert, sepia | 39  |

## Port Notes

**Two layout roles.** Layout, Direction, Alignment, Spacing, Padding and Cap & Baseline set how this Group arranges *its children*. They act only while Layout is on; with Layout off, Padding, gaps and alignment are reset and the children place themselves. Position Type and Margin set how *this Group* behaves as a child. They act only when the Group's parent has Layout on. With any other parent, the Group is always placed by its own Anchor and Position, whatever Position Type says.

**Anchor and Position stop applying under Relative.** With Position Type Relative inside a parent with Layout on, the parent's layout decides the Group's X and Y. Position X/Y and Anchor are ignored, but Position Z still applies.

**Auto components.** Radius and Scale have "auto" components. An auto value is resolved when the layer is drawn:
- Radius: top-right and bottom-left copy top-left; bottom-right copies bottom-left.
- Scale: Y and Z copy X.

So the defaults give four equal corners and uniform scale from a single number.

**Stroke and Shadow groups.** The seven Stroke ports form one setting, and the four Shadow ports form another. Each is drawn only when the group's visibility rule passes (see How It Works).

**Position Type** is shown without a name label in the editor.

## How It Works

**Nothing to compute.** Group has no outputs, and its evaluation step does nothing. Its inputs are read straight into the rendered layer each frame they change. It renders in two ways: its own surface (Background, Radius, Stroke, Shadow, Effects) and its children's layers.

**Placement.** Outside a layout, the Group's Anchor point lands on the same Anchor point of its parent, then shifts by Position in points (Y grows downward). Example: in a 400 × 800 parent, a 100 × 100 Group with Anchor (0.5, 0.5) and Position (0, 0) is centred, with its top-left at (150, 350). With Position (10, 20) it moves 10 right and 20 down. With Anchor (1, 1), its bottom-right corner sits on the parent's bottom-right corner. Pivot does not move the Group; it only sets where Scale and Rotation are centred.

**Inside a parent with Layout on.**
- Relative: the parent places the Group in its stack, and the Group's Margin adds space around it.
- Absolute: the Group leaves the stack, is placed by its own Anchor and Position, and its margins are cleared.

**Layout.** With Layout on, the children are arranged like a flex container.
- **Direction:** Vertical stacks top to bottom. Horizontal stacks left to right. Grid is a horizontal row that wraps.
- **Alignment:** each axis snaps to one of three positions. Below 1/3 means start, above 2/3 means end, anything between means centre. Alignment (0.5, 0) centres the children horizontally and starts them at the top.
- **Spacing:** a positive value becomes the gap between children, X for horizontal gaps and Y for vertical gaps. A negative value makes children overlap by that amount. This is done with margins, and the code notes that negative spacing does not work correctly on grids. The Spacing component along the stacking direction (Y for Vertical, X for Horizontal and Grid) can also be Between, which spreads the children so the first and last touch the edges, or Around, which spaces them evenly with edges included. Either one replaces Alignment along that axis.
- **Padding:** read as top, right, bottom, left, and applies only while Layout is on.

**Size options.**
- **Fixed** sizes are in points; negative values are used as their absolute value.
- **Percentage** sizes are relative to the parent.
- **Grow**, inside a parent with Layout on, takes the remaining space along the parent's stacking direction and stretches across it. A Grow Group placed Absolute in such a parent sizes to the parent instead.
- **Auto** hugs the children, and only when the Group's own Layout is on. The editor offers Auto for a Group only then. With Layout off, an Auto axis has no content to measure, so the engine gives it zero size.

**Fills inside a Group.** A Color Fill or Gradient Fill child fills the whole Group, ignoring Padding, whether or not Layout is on.

**Stroke visibility.** The stroke is drawn only when all of these hold:
- Width is above 0.0001.
- The stroke colour's alpha is above 0.01.
- Start and End differ, if Line Cap is Butt.

An Inside stroke is capped at half the Group's shorter side and always uses Miter joins. Start and End trim the outline, so Start 0 and End 0.5 draws half of the border.

**Shadow visibility.** The shadow is drawn only when Shadow Opacity is above 0.
- With a visible stroke, the shadow follows the stroke's outline, whether or not the Group has children. An Inside or Outside stroke moves that outline in from or out past the Group's edge.
- With no visible stroke, a Group with no children casts a shadow shaped like its own rounded rectangle, even when its Background is transparent.
- With no visible stroke, a Group with children uses no fixed shadow shape. The renderer's code comment describes the result as the shadow "being applied to each layer".

**Corners.** Radius (12, auto, auto, auto) gives all four corners 12. Radius (12, auto, 4, auto) gives top-left and top-right 12, and bottom-left and bottom-right 4. Smoothing switches all corners from circular to continuous curves.

**3D.** Rotation is applied X, then Y, then Z, in degrees. A non-zero X or Y rotation, or a non-zero Position Z, adds perspective, with the screen width as the viewing distance. A Group inside a Perspective Group skips that and uses the Perspective Group's perspective. A Group does not pass a Perspective Group's 3D space on to its own children.

**Opacity and bounds.** Opacity, Shadow Opacity and Shadow Radius declare limits (0–1, 0–1, at least 0). A value outside its limit is clamped to it when the Group reads the input.

**Effects.** An effect left at a neutral value is skipped, for example blur 0, hue 0, saturation 1, contrast 1 or brightness 0.

**Loops.** Looping any input makes one Group per loop index, and each copy gets its own copies of all the children. A shorter loop wraps around (index 3 of a 2-item loop reads item 1). Enable is checked per copy, so Enable [true, false, true] shows only the first and third copies. Children inside a looped Group are not looped again; each child reads its own inputs at its Group's index. Stack only reverses the drawing order of the children, never their order in Layout.

**In the editor.**
- A Group inserted from the library takes the size of its parent and opens expanded in the layer list.
- Grouping selected layers wraps them in a new Group, sized and placed to their combined bounds, with Layout off.
- The Group menu's "With Layout" command creates the Group with Layout on instead. Its shortcut is ⌘⌥G, or ⌘G when the "groups start with layout" preference is on.
- That preference also makes new Groups start with Layout on.

## Examples

- **Card component** - Group a title Text Layer and an Image, give the Group a white Background, Radius 16 and a soft shadow (Shadow Opacity 0.2, Radius 12, Offset (0, 4))
- **Vertical list** - Turn Layout on with Direction Vertical, Spacing (0, 8) and Padding (16, 16, 16, 16) so rows stack and the Group hugs them with Auto height
- **Scroll viewport** - Keep Clip Content on and move an inner Group's Position so only the visible window of a long list shows
- **Move many layers at once** - Drive the Group's Position or Scale from a gesture instead of animating each child
- **Repeated tiles** - Loop the Group's Position from a Loop patch to stamp out one copy of its children per index, each at its own spot
- **Fade a screen section** - Animate the Group's Opacity from 1 to 0 to fade everything inside it together
- **Pinned toolbar** - Inside a Layout parent, set a child Group to Absolute with Anchor (0.5, 1) so it stays at the bottom centre while siblings stack

## Notes

- **Z Index port.** When an engine preference is on, a Z Index input appears after Position Type, and children are drawn in Z Index order before Stack is applied. The harvested Group does not include it.
- **Old documents.** Groups saved under the old prototype `builtin.layer.yoga` load as this patch (asserted in the engine's migration tests).
- **Related patches.** Rectangle draws the same background, corners, stroke and shadow but cannot hold children. Perspective Group is the container to use for shared 3D perspective; it has no background, corner, clip, stroke or shadow ports. Layer Info reads a Group's laid-out position, size and parent at runtime.

## JavaScript

```javascript
// Where a Group lands when its parent has no layout (all values in points).
// Example: frame({w:400,h:800}, {w:100,h:100}, {x:0.5,y:0.5}, {x:0,y:0}) -> {x:150, y:350, w:100, h:100}
function frame(parent, size, anchor, position) {
  return {
    x: parent.w * anchor.x - size.w * anchor.x + position.x,
    y: parent.h * anchor.y - size.h * anchor.y + position.y,
    w: Math.abs(size.w),
    h: Math.abs(size.h),
  };
}

// "auto" Radius corners copy another corner: [TL, TR, BL, BR]
const AUTO = -10000;
function resolveRadius([tl, tr, bl, br]) {
  const TR = tr === AUTO ? tl : tr;
  const BL = bl === AUTO ? tl : bl;
  const BR = br === AUTO ? BL : br;
  return [tl, TR, BL, BR];
}

// Layout on: roughly a CSS flex container.
const snap = (a) => (a < 1 / 3 ? "flex-start" : a > 2 / 3 ? "flex-end" : "center");
function layoutStyle(g) {
  if (!g.layout) return { position: "relative" };      // children place themselves
  const vertical = g.direction === 0;                  // 0 Vertical, 1 Horizontal, 2 Grid
  return {
    display: "flex",
    flexDirection: vertical ? "column" : "row",
    flexWrap: g.direction === 2 ? "wrap" : "nowrap",
    alignItems: snap(vertical ? g.alignment.x : g.alignment.y),
    justifyContent: snap(vertical ? g.alignment.y : g.alignment.x),
    columnGap: Math.max(g.spacing.x, 0) + "px",
    rowGap: Math.max(g.spacing.y, 0) + "px",
    padding: g.padding.map((p) => p + "px").join(" "), // top right bottom left
    overflow: g.clipContent ? "hidden" : "visible",
    opacity: g.opacity,
  };
}
```

## Swift

```swift
import SwiftUI

// Group with Layout on, Direction Vertical, Spacing 8, Padding 16, Auto size:
struct CardGroup<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: 8) { content }  // Direction / Alignment / Spacing
            .padding(16)                                     // Padding
            .background(Color.white)                         // Background
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous)) // Radius + Smoothing + Clip Content
            .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(.black, lineWidth: 1)) // Stroke, Inside
            .shadow(color: .black.opacity(0.2), radius: 12, x: 0, y: 4) // Shadow
            .opacity(1.0)                                    // Opacity
            .rotation3DEffect(.degrees(0), axis: (x: 0, y: 0, z: 1), anchor: .center) // Rotation about Pivot
            .scaleEffect(1.0, anchor: .center)               // Scale about Pivot
            .blendMode(.normal)                              // Blend Mode
    }
}

// Group with Layout off: children place themselves; a ZStack sized to the Group's Size.
// ZStack(alignment: .topLeading) { ... }.frame(width: 300, height: 300).clipped()
```

## Sample

```json
{
  "identifier": 8919831008271457931,
  "builtin": "LAYER",
  "prototype": "builtin.layer.layer",
  "layerHierarchy": {"identifier": 0},
  "name": "Group",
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
      "defaultValue": {"type": "DIMENSION_VEC2", "dimensionVec2Val": {
        "x": {"type": "FIXED", "value": 300.0},
        "y": {"type": "FIXED", "value": 300.0}
      }},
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
      "tag": 28,
      "name": "Clip Content",
      "typeInfo": {"type": "BOOLEAN", "subtype": 0},
      "defaultValue": {"type": "BOOLEAN", "boolVal": true},
      "editorData": {"type": "MAP", "mapVal": [
        {"key": "category", "value": {"type": "STRING", "strVal": "Content"}}
      ]},
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 41,
      "name": "Stack",
      "typeInfo": {"type": "INTEGER", "subtype": 2},
      "defaultValue": {"type": "INTEGER", "intVal": 0},
      "editorData": {"type": "MAP", "mapVal": [
        {"key": "category", "value": {"type": "STRING", "strVal": "Content"}},
        {"key": "enumOptions", "value": {"type": "ARRAY", "arrayVal": {"value": [
          {"type": "STRING", "strVal": "First On Top"},
          {"type": "STRING", "strVal": "Last On Top"}
        ]}}}
      ]},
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
      "tag": 408,
      "name": "Layout",
      "typeInfo": {"type": "BOOLEAN", "subtype": 0},
      "defaultValue": {"type": "BOOLEAN", "boolVal": false},
      "editorData": {"type": "MAP", "mapVal": [
        {"key": "category", "value": {"type": "STRING", "strVal": "Layout"}}
      ]},
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 401,
      "name": "Direction",
      "typeInfo": {"type": "INTEGER", "subtype": 2},
      "defaultValue": {"type": "INTEGER", "intVal": 0},
      "editorData": {"type": "MAP", "mapVal": [
        {"key": "category", "value": {"type": "STRING", "strVal": "Layout"}},
        {"key": "enumOptions", "value": {"type": "ARRAY", "arrayVal": {"value": [
          {"type": "STRING", "strVal": "Vertical"},
          {"type": "STRING", "strVal": "Horizontal"},
          {"type": "STRING", "strVal": "Grid"}
        ]}}}
      ]},
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 403,
      "name": "Alignment",
      "typeInfo": {"type": "VEC2", "subtype": 5},
      "defaultValue": {"type": "VEC2", "float2Val": {"x": 0.0, "y": 0.0}},
      "editorData": {"type": "MAP", "mapVal": [
        {"key": "category", "value": {"type": "STRING", "strVal": "Layout"}}
      ]},
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 407,
      "name": "Spacing",
      "typeInfo": {"type": "SPACING_VEC2", "subtype": 0},
      "defaultValue": {"type": "SPACING_VEC2", "spacingVec2Val": {
        "x": {"type": "FIXED", "value": 0.0},
        "y": {"type": "FIXED", "value": 0.0}
      }},
      "editorData": {"type": "MAP", "mapVal": [
        {"key": "category", "value": {"type": "STRING", "strVal": "Layout"}}
      ]},
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 406,
      "name": "Padding",
      "typeInfo": {"type": "VEC4", "subtype": 12},
      "defaultValue": {"type": "VEC4", "float4Val": {"x": 0.0, "y": 0.0, "z": 0.0, "w": 0.0}},
      "editorData": {"type": "MAP", "mapVal": [
        {"key": "category", "value": {"type": "STRING", "strVal": "Layout"}}
      ]},
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 405,
      "name": "Margin",
      "typeInfo": {"type": "VEC4", "subtype": 12},
      "defaultValue": {"type": "VEC4", "float4Val": {"x": 0.0, "y": 0.0, "z": 0.0, "w": 0.0}},
      "editorData": {"type": "MAP", "mapVal": [
        {"key": "category", "value": {"type": "STRING", "strVal": "Layout"}}
      ]},
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 417,
      "name": "Cap & Baseline",
      "typeInfo": {"type": "BOOLEAN", "subtype": 0},
      "defaultValue": {"type": "BOOLEAN", "boolVal": false},
      "editorData": {"type": "MAP", "mapVal": [
        {"key": "category", "value": {"type": "STRING", "strVal": "Layout"}}
      ]},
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
      "editorData": {"type": "MAP", "mapVal": [
        {"key": "category", "value": {"type": "STRING", "strVal": "Stroke"}}
      ]},
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 20,
      "name": "Width",
      "typeInfo": {"type": "FLOAT", "subtype": 2},
      "defaultValue": {"type": "FLOAT", "floatVal": 0.0},
      "editorData": {"type": "MAP", "mapVal": [
        {"key": "category", "value": {"type": "STRING", "strVal": "Stroke"}}
      ]},
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 21,
      "name": "Start",
      "typeInfo": {"type": "FLOAT", "subtype": 6},
      "defaultValue": {"type": "FLOAT", "floatVal": 0.0},
      "editorData": {"type": "MAP", "mapVal": [
        {"key": "category", "value": {"type": "STRING", "strVal": "Stroke"}}
      ]},
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 22,
      "name": "End",
      "typeInfo": {"type": "FLOAT", "subtype": 6},
      "defaultValue": {"type": "FLOAT", "floatVal": 1.0},
      "editorData": {"type": "MAP", "mapVal": [
        {"key": "category", "value": {"type": "STRING", "strVal": "Stroke"}}
      ]},
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 27,
      "name": "Line Cap",
      "typeInfo": {"type": "INTEGER", "subtype": 2},
      "defaultValue": {"type": "INTEGER", "intVal": 0},
      "editorData": {"type": "MAP", "mapVal": [
        {"key": "category", "value": {"type": "STRING", "strVal": "Stroke"}},
        {"key": "enumOptions", "value": {"type": "ARRAY", "arrayVal": {"value": [
          {"type": "STRING", "strVal": "Butt"},
          {"type": "STRING", "strVal": "Round"},
          {"type": "STRING", "strVal": "Square"}
        ]}}}
      ]},
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 34,
      "name": "Line Join",
      "typeInfo": {"type": "INTEGER", "subtype": 2},
      "defaultValue": {"type": "INTEGER", "intVal": 0},
      "editorData": {"type": "MAP", "mapVal": [
        {"key": "category", "value": {"type": "STRING", "strVal": "Stroke"}},
        {"key": "enumOptions", "value": {"type": "ARRAY", "arrayVal": {"value": [
          {"type": "STRING", "strVal": "Miter"},
          {"type": "STRING", "strVal": "Round"},
          {"type": "STRING", "strVal": "Bevel"}
        ]}}}
      ]},
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 29,
      "name": "Position",
      "typeInfo": {"type": "INTEGER", "subtype": 2},
      "defaultValue": {"type": "INTEGER", "intVal": 1},
      "editorData": {"type": "MAP", "mapVal": [
        {"key": "category", "value": {"type": "STRING", "strVal": "Stroke"}},
        {"key": "enumOptions", "value": {"type": "ARRAY", "arrayVal": {"value": [
          {"type": "STRING", "strVal": "Inside"},
          {"type": "STRING", "strVal": "Center"},
          {"type": "STRING", "strVal": "Outside"}
        ]}}}
      ]},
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
      "editorData": {"type": "MAP", "mapVal": [
        {"key": "category", "value": {"type": "STRING", "strVal": "Shadow"}}
      ]},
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
      "editorData": {"type": "MAP", "mapVal": [
        {"key": "category", "value": {"type": "STRING", "strVal": "Shadow"}}
      ]},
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
      "editorData": {"type": "MAP", "mapVal": [
        {"key": "category", "value": {"type": "STRING", "strVal": "Shadow"}}
      ]},
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 162,
      "name": "Offset",
      "typeInfo": {"type": "VEC2", "subtype": 1},
      "defaultValue": {"type": "VEC2", "float2Val": {"x": 0.0, "y": 0.0}},
      "editorData": {"type": "MAP", "mapVal": [
        {"key": "category", "value": {"type": "STRING", "strVal": "Shadow"}}
      ]},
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
      "editorData": {"type": "MAP", "mapVal": [
        {"key": "category", "value": {"type": "STRING", "strVal": "Transform"}}
      ]},
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 4,
      "name": "Rotation",
      "typeInfo": {"type": "VEC3", "subtype": 3},
      "defaultValue": {"type": "VEC3", "float3Val": {"x": 0.0, "y": 0.0, "z": 0.0}},
      "editorData": {"type": "MAP", "mapVal": [
        {"key": "category", "value": {"type": "STRING", "strVal": "Transform"}}
      ]},
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 5,
      "name": "Pivot",
      "typeInfo": {"type": "VEC3", "subtype": 5},
      "defaultValue": {"type": "VEC3", "float3Val": {"x": 0.5, "y": 0.5, "z": 0.0}},
      "editorData": {"type": "MAP", "mapVal": [
        {"key": "category", "value": {"type": "STRING", "strVal": "Transform"}}
      ]},
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 38,
      "name": "Blend Mode",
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
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 39,
      "name": "Effects",
      "typeInfo": {"type": "LAYER_EFFECTS", "subtype": 0},
      "defaultValue": {"type": "LAYER_EFFECTS", "layerEffectsVal": {}},
      "editorData": {"type": "MAP", "mapVal": [
        {"key": "category", "value": {"type": "STRING", "strVal": "Filters"}}
      ]},
      "loopBehavior": "Default",
      "virtualPortID": 0
    }
  ],
  "outputs": [],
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
  "title": "builtin.layer.layer instance",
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
      "const": "LAYER"
    },
    "prototype": {
      "const": "builtin.layer.layer"
    },
    "name": {
      "type": "string",
      "default": "Group"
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
              "description": "Shows the Group and its children; off removes them from the render"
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
              "description": "Offset in points from the Anchor point; Z moves the Group toward or away from the viewer"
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
              "description": "`0 Relative, 1 Absolute`. Relative lets a parent's Layout place the Group; Absolute keeps its own Anchor and Position"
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
              "description": "Width and height: fixed points, a percentage of the parent, Grow, or Auto (hug the children, Layout on only)"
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
              "description": "Point on the Group pinned to the same point on its parent, (0, 0) top-left to (1, 1) bottom-right"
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
              "const": "Clip Content",
              "description": "Cuts off children where they extend past the Group's bounds"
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
              "const": 28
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
              "const": "Stack",
              "description": "`0 First On Top, 1 Last On Top`. Which end of the child list draws in front; layout order is unchanged"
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
              "const": 41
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
              "description": "Solid colour or gradient filling the Group behind its children"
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
              "const": "Opacity",
              "description": "Transparency of the Group and everything inside it, 0 invisible to 1 opaque"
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
              "description": "Corner radius in points: top-left, top-right, bottom-left, bottom-right; an auto corner copies another corner"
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
              "description": "Draws continuous (smoothed) corners instead of circular arcs"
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
              "const": "Layout",
              "description": "Turns the Group into a layout container that arranges its children"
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
              "const": 408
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
              "const": "Direction",
              "description": "`0 Vertical, 1 Horizontal, 2 Grid`. How Layout stacks the children; Grid is a horizontal row that wraps"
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
              "const": 401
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
              "description": "Where Layout places the children inside the Group, (0, 0) top-left to (1, 1) bottom-right"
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
              "const": 403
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
              "const": "Spacing",
              "description": "Layout gap between children, X horizontal and Y vertical; can also be set to Between or Around"
            },
            "typeInfo": {
              "type": "object",
              "required": [
                "type"
              ],
              "properties": {
                "type": {
                  "const": "SPACING_VEC2"
                },
                "subtype": {
                  "const": 0
                }
              }
            },
            "tag": {
              "const": 407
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
              "const": "Padding",
              "description": "Layout inset between the Group's edges and its children: top, right, bottom, left"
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
              "const": 406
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
              "description": "Space kept around this Group when a parent's Layout places it: top, right, bottom, left"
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
              "const": "Cap & Baseline",
              "description": "Lays out auto-height text children by cap height and baseline instead of full line height"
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
              "const": 417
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
              "description": "Stroke colour (solid or gradient)"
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
              "description": "Stroke thickness in points; 0 draws no stroke"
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
              "description": "Stroke start point along the outline, 0 to 1"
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
              "description": "Stroke end point along the outline, 0 to 1"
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
              "description": "`0 Butt, 1 Round, 2 Square`. Stroke end shape where the outline is cut by Start and End"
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
              "description": "`0 Miter, 1 Round, 2 Bevel`. Stroke corner shape"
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
              "description": "`0 Inside, 1 Center, 2 Outside`. Where the stroke sits relative to the Group's edge"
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
              "description": "Shadow colour"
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
              "description": "Shadow strength; 0 means no shadow"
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
              "description": "Shadow shift in points, X right and Y down"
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
              "description": "Transform scale factor on X, Y and Z around the Pivot; auto Y and Z copy X"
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
              "description": "Transform rotation in degrees around the X, Y and Z axes, about the Pivot"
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
              "description": "Transform origin for Scale and Rotation, (0.5, 0.5) is the centre"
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
              "description": "`0 Normal, 1 Darken, 2 Multiply, 3 Color Burn, 4 Lighten, 5 Screen, 6 Color Dodge, 7 Overlay, 8 Soft Light, 9 Hard Light, 10 Difference, 11 Exclusion, 12 Hue, 13 Saturation, 14 Color, 15 Luminosity, 16 Plus Lighter, 17 Plus Darker`. How the Group composites onto what is behind it"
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
              "description": "Filters applied to the Group, e.g. blur, hue rotation, saturation, brightness, contrast, invert, sepia"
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
      "minItems": 34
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
