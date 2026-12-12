---
name: Sublayer Container
prototype: builtin.layer.sublayerPlaceholder
category: Other
layer: true
container: true
stateful: false
deviceFunction: false
component: false
variableType: false
keywords: [sublayer container, sublayer placeholder, slot, content slot, children, child layers, component children, nested layers, wrapper, outlet, custom component, container]
aliases: []
shortcut: null
libraryTags: []
availableInComponentsOnly: true
---

## Short Description

Marks the slot in a component where its instances' child layers appear.

## Pseudocode

```
sublayerContainer(layerProps) -> layer(layerProps, children: instance.childLayers)  // empty outside an instance
```

## Description

The Sublayer Container is a layer you place inside a component to mark where that component's children go. Layers nested under an instance of the component render inside it, laid out, stacked and clipped by the container's own Group-style properties. It can only be added inside a component.

## Ports

### Inputs

| Name           | Type               | typeInfo                               | Default                | Loop           | Category  | Description | Tag |
|----------------|--------------------|----------------------------------------|------------------------|----------------|-----------|-------------|-----|
| Enable         | Boolean            | `BOOLEAN`                              | true                   | Loop the Patch |           | Shows or hides the container and every child layer placed in the component instance | 1   |
| Position       | Point 3D           | `VEC3` subtype 1 (Point 3D)            | (0, 0, 0)              | Loop the Patch |           | Where the container sits inside the component, measured from its Anchor; ignored when a parent layout places it | 2   |
| Position Type  | Position Type      | `INTEGER` subtype 3 (Position Type)    | 0                      | Loop the Patch |           | `0 Relative, 1 Absolute`: whether the containing layer's layout places the container or its own Anchor and Position do | 30  |
| Size           | Size               | `DIMENSION_VEC2`                       | (300, 300)             | Loop the Patch |           | Width and height of the area the instance's children render in | 3   |
| Anchor         | Anchor             | `VEC2` subtype 5 (Anchor)              | (0, 0)                 | Loop the Patch |           | Origin point on the container, pinned to the same point on its parent | 14  |
| Clip Content   | Boolean            | `BOOLEAN`                              | true                   | Loop the Patch | Content   | Clips the instance's children to the container's bounds | 28  |
| Stack          | Enum               | `INTEGER` subtype 2 (Enum)             | 0                      | Loop the Patch | Content   | `0 First On Top, 1 Last On Top`: which of the instance's children draws on top | 41  |
| Background     | Color              | `COLOR`                                | rgba(0.5, 0.5, 0.5, 0) | Loop the Patch |           | Fill behind the children; transparent by default | 6   |
| Opacity        | Progress           | `FLOAT` subtype 6 (Progress)           | 1                      | Loop the Patch |           | Opacity of the container and everything in it, held to 0–1 | 7   |
| Radius         | Corner Radius      | `VEC4` subtype 13 (Corner Radius)      | (0, auto, auto, auto)  | Loop the Patch |           | Corner radius for top-left, top-right, bottom-left, bottom-right; auto corners copy another corner | 24  |
| Smoothing      | Boolean            | `BOOLEAN`                              | false                  | Loop the Patch |           | Draws the rounded corners as smoothed curves | 40  |
| Layout         | Boolean            | `BOOLEAN`                              | false                  | Loop the Patch | Layout    | Turns on automatic layout of the instance's children | 408 |
| Direction      | Enum               | `INTEGER` subtype 2 (Enum)             | 0                      | Loop the Patch | Layout    | `0 Vertical, 1 Horizontal, 2 Grid`: how Layout arranges the children; Grid wraps onto new rows | 401 |
| Alignment      | Anchor             | `VEC2` subtype 5 (Anchor)              | (0, 0)                 | Loop the Patch | Layout    | Where Layout places the children inside the container | 403 |
| Spacing        | Spacing            | `SPACING_VEC2`                         | (0, 0)                 | Loop the Patch | Layout    | Gap Layout leaves between neighboring children | 407 |
| Padding        | Edges              | `VEC4` subtype 12 (Edges)              | (0, 0, 0, 0)           | Loop the Patch | Layout    | Inset from the container's top, right, bottom and left edges when Layout is on | 406 |
| Margin         | Edges              | `VEC4` subtype 12 (Edges)              | (0, 0, 0, 0)           | Loop the Patch | Layout    | Space kept around the container (top, right, bottom, left) when its parent's layout places it | 405 |
| Cap & Baseline | Boolean            | `BOOLEAN`                              | false                  | Loop the Patch | Layout    | When Layout is on, sizes auto-height child text from cap height to baseline | 417 |
| Color          | Color              | `COLOR`                                | rgba(0, 0, 0, 1)       | Loop the Patch | Stroke    | Stroke color of the container's border | 18  |
| Width          | Number             | `FLOAT` subtype 2 (Number)             | 0                      | Loop the Patch | Stroke    | Stroke width; 0 draws no border | 20  |
| Start          | Progress           | `FLOAT` subtype 6 (Progress)           | 0                      | Loop the Patch | Stroke    | Stroke start: where along the border the stroke begins | 21  |
| End            | Progress           | `FLOAT` subtype 6 (Progress)           | 1                      | Loop the Patch | Stroke    | Stroke end: where along the border the stroke stops | 22  |
| Line Cap       | Enum               | `INTEGER` subtype 2 (Enum)             | 0                      | Loop the Patch | Stroke    | `0 Butt, 1 Round, 2 Square`: stroke end shape | 27  |
| Line Join      | Enum               | `INTEGER` subtype 2 (Enum)             | 0                      | Loop the Patch | Stroke    | `0 Miter, 1 Round, 2 Bevel`: stroke corner shape | 34  |
| Position       | Enum               | `INTEGER` subtype 2 (Enum)             | 1                      | Loop the Patch | Stroke    | `0 Inside, 1 Center, 2 Outside`: stroke position relative to the container's edge | 29  |
| Color          | Color (solid only) | `COLOR` subtype 1 (Color (solid only)) | rgba(0, 0, 0, 1)       | Loop the Patch | Shadow    | Shadow color | 160 |
| Opacity        | Progress           | `FLOAT` subtype 6 (Progress)           | 0                      | Loop the Patch | Shadow    | Shadow opacity, held to 0–1; 0 draws no shadow | 161 |
| Radius         | Number             | `FLOAT`                                | 1                      | Loop the Patch | Shadow    | Shadow blur radius, never below 0 | 163 |
| Offset         | Position           | `VEC2` subtype 1 (Position)            | (0, 0)                 | Loop the Patch | Shadow    | Shadow offset from the container | 162 |
| Scale          | Point 3D           | `VEC3` subtype 6 (Point 3D)            | (1, auto, auto)        | Loop the Patch | Transform | Transform scale on X, Y and Z; auto Y and Z copy X | 13  |
| Rotation       | Rotation 3D        | `VEC3` subtype 3 (Rotation 3D)         | (0, 0, 0)              | Loop the Patch | Transform | Transform rotation around X, Y and Z | 4   |
| Pivot          | Point 3D           | `VEC3` subtype 5 (Point 3D)            | (0.5, 0.5, 0)          | Loop the Patch | Transform | Point that Scale and Rotation turn around | 5   |
| Blend Mode     | Enum               | `INTEGER` subtype 2 (Enum)             | 0                      | Loop the Patch | Filters   | `0 Normal, 1 Darken, 2 Multiply, 3 Color Burn, 4 Lighten, 5 Screen, 6 Color Dodge, 7 Overlay, 8 Soft Light, 9 Hard Light, 10 Difference, 11 Exclusion, 12 Hue, 13 Saturation, 14 Color, 15 Luminosity, 16 Plus Lighter, 17 Plus Darker`: how the container composites over what is behind it | 38  |
| Effects        | Layer Effects      | `LAYER_EFFECTS`                        | Empty                  | Loop the Patch | Filters   | Stack of image filter effects applied to the container's content | 39  |

## Port Notes

**No outputs.** The patch computes nothing in the graph. Every input goes to the renderer, which draws the container as a layer.

**Same ports as Group.** The port list matches Group's port for port: same names, order, defaults and editor data. The Layout group (Layout, Direction, Alignment, Spacing, Padding, Cap & Baseline) arranges the children the component instance supplies. Margin, Position Type, Position and Anchor place the container itself within its parent inside the component.

**Position Type only matters under a parent layout.** It only takes effect when the container's parent inside the component has Layout on. Without a parent layout the container is always placed by Anchor and Position, whatever Position Type says. Margin applies only when the parent layout places the container (Relative).

**Layout ports depend on Layout.** Direction, Alignment, Spacing, Padding and Cap & Baseline do nothing until Layout is on.

**Auto components.** Radius and Scale treat a component value of −10000 as "auto". On Radius, an auto top-right or bottom-left corner copies top-left, and an auto bottom-right corner copies bottom-left (so it reaches top-left if bottom-left is also auto). On Scale, an auto Y or Z copies X. With the defaults, all four corners are 0 and the scale is uniform 1.

## How It Works

The Sublayer Container marks where a component's children go. Build a component, put a Sublayer Container somewhere in its layer hierarchy, and every instance of that component can take child layers. The layers nested under the instance in the layer list render inside the Sublayer Container. They are not drawn at the instance itself.

**Placing one.** The patch only appears in the patch picker when you are inserting inside a component. When you insert it, the editor adds a placeholder child under it. That placeholder is the slot the instance's children are swapped into. When a component already holds a Sublayer Container, an edit that inserts more than one at once fails with "Unable to insert multiple Sublayer Containers in components." Inside the component, the layer list won't let you drop other layers into the Sublayer Container. Its contents always come from the instance.

**Children become direct children.** The instance's child layers are inserted straight into the Sublayer Container's list of sublayers, with no extra wrapper layer. So the container's own settings act on them directly:
- Layout, Direction, Alignment, Spacing and Padding arrange them.
- Stack decides their draw order. With First On Top, the first child in the list draws above the rest.
- Clip Content (on by default) clips them to the container's Size.

**Seen on its own.** If you view the component directly rather than through an instance, there are no children to swap in. The container draws only its own background, border and shadow, and with the defaults (transparent background, 0 stroke width, 0 shadow opacity) it draws nothing visible.

**Enable.** Turning Enable off removes the container and all the instance's children from the render. One exception: when the editor shows the component as an artboard, the Sublayer Container is forced on so the artboard displays even if Enable is off.

**Looping.** If the component instance itself is looped into several copies, each copy shows its own Sublayer Container and children. The exception is legacy components that don't use per-port loop behaviors: there the copies share one container, so only the first copy shows the Sublayer Container and the children, and the others leave it out so the children aren't duplicated. In either case the Sublayer Container doesn't loop on its own inputs while the instance is looped. If the component instance is not looped, the Sublayer Container can loop from its own inputs like any other layer. Every input is read one item per loop index, and shorter loops repeat.

**Values the renderer limits.**
- Opacity and shadow Opacity are held to 0–1 when read: 1.4 becomes 1.
- Shadow Radius is held at 0 or more.
- No border is drawn while Width is 0.0001 or less, or while the stroke Color's alpha is 0.01 or less.
- No shadow is drawn while shadow Opacity is 0.
- Stroke Start and End have no declared bounds.

**Cap & Baseline.** This only takes effect when Layout is on. It applies to child text layers whose height is auto: they are sized from their cap height to their baseline instead of their full line height.

## Examples

- **Card with a content slot** - A rounded card component whose Sublayer Container sits below a fixed header, so each card instance supplies its own body layers
- **Screen template** - A screen component with a status bar and navigation bar, with a Sublayer Container filling the space between them for each screen's content
- **Vertical list wrapper** - A list component whose Sublayer Container has Layout on, Direction Vertical and Spacing 8, so any rows dropped under an instance stack automatically
- **Button with custom icon** - A button component with a small Sublayer Container next to its label, letting each instance provide its own icon layer
- **Clipped modal sheet** - A sheet component with Clip Content on and a top Radius, so whatever content an instance holds is trimmed to the sheet's rounded shape
- **Padded grid** - A gallery component whose Sublayer Container uses Direction Grid and Padding 16, wrapping instance thumbnails into rows
- **Overlay ordering** - A component whose Sublayer Container uses Stack Last On Top, so the last child layer under the instance draws above the others

## Notes

- The prototype ID `builtin.layer.sublayerPlaceholder` comes from the patch's original name, Sublayer Placeholder. The ID was kept so existing documents still resolve.
- Rendering-wise it is the same layer type as Group, with the same port set. The difference is where its children come from: the component instance, not its own layer list.
- When the engine's Z Index preference is on, the prototype adds a Z Index port after Position Type, as Group does. The harvested patch doesn't include that port.
- Any component whose layer hierarchy contains a Sublayer Container becomes a component whose instances accept child layers in the layer list.

## JavaScript

```javascript
// A component's Sublayer Container works like a slot: the instance's children render inside it.
function SublayerContainer(props, instanceChildren) {
  if (!props.enable) return null;               // hides the container and every child
  const children = instanceChildren ?? [];      // empty when the component is viewed on its own
  return {
    type: "layer",
    position: props.position, size: props.size, anchor: props.anchor,
    clip: props.clipContent,                    // children clipped to size (default true)
    background: props.background,
    opacity: Math.min(1, Math.max(0, props.opacity)),
    layout: props.layout
      ? { direction: props.direction, align: props.alignment, gap: props.spacing, padding: props.padding }
      : null,
    // First On Top: earlier children draw above later ones
    children: props.stack === 0 ? [...children].reverse() : children, // array order = paint order, last painted on top
  };
}

// Component definition: <Card><Header/><SublayerContainer/></Card>
// Instance usage:       <Card>{rowA}{rowB}</Card>  -> rowA, rowB render in the slot
```

## Swift

```swift
// SwiftUI equivalent: a container view whose content is supplied by the caller.
struct Card<Content: View>: View {
    @ViewBuilder var content: () -> Content     // the instance's child layers

    var body: some View {
        VStack(spacing: 0) {
            Header()
            // The Sublayer Container: the slot where caller content appears
            VStack(alignment: .leading, spacing: 8) {   // Layout on, Direction Vertical
                content()
            }
            .padding(16)                                 // Padding
            .frame(width: 300, height: 300, alignment: .topLeading) // Size, Alignment
            .clipped()                                   // Clip Content
        }
    }
}

// Usage: children nested under the instance
Card {
    Text("Row A")
    Text("Row B")
}
```

## Sample

```json
{
  "identifier": 1628970564056187554,
  "builtin": "SUBLAYER_CONTAINER",
  "prototype": "builtin.layer.sublayerPlaceholder",
  "layerHierarchy": {"identifier": 0},
  "name": "Sublayer Container",
  "inputs": [
    {"identifier": 0, "tag": 1, "name": "Enable", "typeInfo": {"type": "BOOLEAN", "subtype": 0}, "defaultValue": {"type": "BOOLEAN", "boolVal": true}, "editorData": {"type": "MAP", "mapVal": []}, "loopBehavior": "Default", "virtualPortID": 0},
    {"identifier": 0, "tag": 2, "name": "Position", "typeInfo": {"type": "VEC3", "subtype": 1}, "defaultValue": {"type": "VEC3", "float3Val": {"x": 0.0, "y": 0.0, "z": 0.0}}, "editorData": {"type": "MAP", "mapVal": []}, "loopBehavior": "Default", "virtualPortID": 0},
    {"identifier": 0, "tag": 30, "name": "Position Type", "typeInfo": {"type": "INTEGER", "subtype": 3}, "defaultValue": {"type": "INTEGER", "intVal": 0}, "editorData": {"type": "MAP", "mapVal": [
      {"key": "enumOptions", "value": {"type": "ARRAY", "arrayVal": {"value": [{"type": "STRING", "strVal": "Relative"}, {"type": "STRING", "strVal": "Absolute"}]}}},
      {"key": "hiddenName", "value": {"type": "BOOLEAN", "boolVal": true}}
    ]}, "loopBehavior": "Default", "virtualPortID": 0},
    {"identifier": 0, "tag": 3, "name": "Size", "typeInfo": {"type": "DIMENSION_VEC2", "subtype": 0}, "defaultValue": {"type": "DIMENSION_VEC2", "dimensionVec2Val": {"x": {"type": "FIXED", "value": 300.0}, "y": {"type": "FIXED", "value": 300.0}}}, "editorData": {"type": "MAP", "mapVal": []}, "loopBehavior": "Default", "virtualPortID": 0},
    {"identifier": 0, "tag": 14, "name": "Anchor", "typeInfo": {"type": "VEC2", "subtype": 5}, "defaultValue": {"type": "VEC2", "float2Val": {"x": 0.0, "y": 0.0}}, "editorData": {"type": "MAP", "mapVal": []}, "loopBehavior": "Default", "virtualPortID": 0},
    {"identifier": 0, "tag": 28, "name": "Clip Content", "typeInfo": {"type": "BOOLEAN", "subtype": 0}, "defaultValue": {"type": "BOOLEAN", "boolVal": true}, "editorData": {"type": "MAP", "mapVal": [
      {"key": "category", "value": {"type": "STRING", "strVal": "Content"}}
    ]}, "loopBehavior": "Default", "virtualPortID": 0},
    {"identifier": 0, "tag": 41, "name": "Stack", "typeInfo": {"type": "INTEGER", "subtype": 2}, "defaultValue": {"type": "INTEGER", "intVal": 0}, "editorData": {"type": "MAP", "mapVal": [
      {"key": "category", "value": {"type": "STRING", "strVal": "Content"}},
      {"key": "enumOptions", "value": {"type": "ARRAY", "arrayVal": {"value": [{"type": "STRING", "strVal": "First On Top"}, {"type": "STRING", "strVal": "Last On Top"}]}}}
    ]}, "loopBehavior": "Default", "virtualPortID": 0},
    {"identifier": 0, "tag": 6, "name": "Background", "typeInfo": {"type": "COLOR", "subtype": 0}, "defaultValue": {"type": "COLOR", "gradientColorVal": {"gradientStops": [{"position": 0.0, "color": {"x": 0.5, "y": 0.5, "z": 0.5, "w": 0.0}}], "type": "NONE", "startPosition": {"x": 0.0, "y": 0.0}, "endPosition": {"x": 1.0, "y": 1.0}, "ratio": 1}}, "editorData": {"type": "MAP", "mapVal": []}, "loopBehavior": "Default", "virtualPortID": 0},
    {"identifier": 0, "tag": 7, "name": "Opacity", "typeInfo": {"type": "FLOAT", "subtype": 6, "minimumValue": {"type": "FLOAT", "floatVal": 0.0}, "maximumValue": {"type": "FLOAT", "floatVal": 1.0}}, "defaultValue": {"type": "FLOAT", "floatVal": 1.0}, "editorData": {"type": "MAP", "mapVal": []}, "loopBehavior": "Default", "virtualPortID": 0},
    {"identifier": 0, "tag": 24, "name": "Radius", "typeInfo": {"type": "VEC4", "subtype": 13, "autoSentinelValue": {"type": "INTEGER", "intVal": -10000}, "dependencyVector": [0, 0, 0, 2]}, "defaultValue": {"type": "VEC4", "float4Val": {"x": 0.0, "y": -10000.0, "z": -10000.0, "w": -10000.0}}, "editorData": {"type": "MAP", "mapVal": []}, "loopBehavior": "Default", "virtualPortID": 0},
    {"identifier": 0, "tag": 40, "name": "Smoothing", "typeInfo": {"type": "BOOLEAN", "subtype": 0}, "defaultValue": {"type": "BOOLEAN", "boolVal": false}, "editorData": {"type": "MAP", "mapVal": []}, "loopBehavior": "Default", "virtualPortID": 0},
    {"identifier": 0, "tag": 408, "name": "Layout", "typeInfo": {"type": "BOOLEAN", "subtype": 0}, "defaultValue": {"type": "BOOLEAN", "boolVal": false}, "editorData": {"type": "MAP", "mapVal": [
      {"key": "category", "value": {"type": "STRING", "strVal": "Layout"}}
    ]}, "loopBehavior": "Default", "virtualPortID": 0},
    {"identifier": 0, "tag": 401, "name": "Direction", "typeInfo": {"type": "INTEGER", "subtype": 2}, "defaultValue": {"type": "INTEGER", "intVal": 0}, "editorData": {"type": "MAP", "mapVal": [
      {"key": "category", "value": {"type": "STRING", "strVal": "Layout"}},
      {"key": "enumOptions", "value": {"type": "ARRAY", "arrayVal": {"value": [{"type": "STRING", "strVal": "Vertical"}, {"type": "STRING", "strVal": "Horizontal"}, {"type": "STRING", "strVal": "Grid"}]}}}
    ]}, "loopBehavior": "Default", "virtualPortID": 0},
    {"identifier": 0, "tag": 403, "name": "Alignment", "typeInfo": {"type": "VEC2", "subtype": 5}, "defaultValue": {"type": "VEC2", "float2Val": {"x": 0.0, "y": 0.0}}, "editorData": {"type": "MAP", "mapVal": [
      {"key": "category", "value": {"type": "STRING", "strVal": "Layout"}}
    ]}, "loopBehavior": "Default", "virtualPortID": 0},
    {"identifier": 0, "tag": 407, "name": "Spacing", "typeInfo": {"type": "SPACING_VEC2", "subtype": 0}, "defaultValue": {"type": "SPACING_VEC2", "spacingVec2Val": {"x": {"type": "FIXED", "value": 0.0}, "y": {"type": "FIXED", "value": 0.0}}}, "editorData": {"type": "MAP", "mapVal": [
      {"key": "category", "value": {"type": "STRING", "strVal": "Layout"}}
    ]}, "loopBehavior": "Default", "virtualPortID": 0},
    {"identifier": 0, "tag": 406, "name": "Padding", "typeInfo": {"type": "VEC4", "subtype": 12}, "defaultValue": {"type": "VEC4", "float4Val": {"x": 0.0, "y": 0.0, "z": 0.0, "w": 0.0}}, "editorData": {"type": "MAP", "mapVal": [
      {"key": "category", "value": {"type": "STRING", "strVal": "Layout"}}
    ]}, "loopBehavior": "Default", "virtualPortID": 0},
    {"identifier": 0, "tag": 405, "name": "Margin", "typeInfo": {"type": "VEC4", "subtype": 12}, "defaultValue": {"type": "VEC4", "float4Val": {"x": 0.0, "y": 0.0, "z": 0.0, "w": 0.0}}, "editorData": {"type": "MAP", "mapVal": [
      {"key": "category", "value": {"type": "STRING", "strVal": "Layout"}}
    ]}, "loopBehavior": "Default", "virtualPortID": 0},
    {"identifier": 0, "tag": 417, "name": "Cap & Baseline", "typeInfo": {"type": "BOOLEAN", "subtype": 0}, "defaultValue": {"type": "BOOLEAN", "boolVal": false}, "editorData": {"type": "MAP", "mapVal": [
      {"key": "category", "value": {"type": "STRING", "strVal": "Layout"}}
    ]}, "loopBehavior": "Default", "virtualPortID": 0},
    {"identifier": 0, "tag": 18, "name": "Color", "typeInfo": {"type": "COLOR", "subtype": 0}, "defaultValue": {"type": "COLOR", "gradientColorVal": {"gradientStops": [{"position": 0.0, "color": {"x": 0.0, "y": 0.0, "z": 0.0, "w": 1.0}}], "type": "NONE", "startPosition": {"x": 0.0, "y": 0.0}, "endPosition": {"x": 1.0, "y": 1.0}, "ratio": 1}}, "editorData": {"type": "MAP", "mapVal": [
      {"key": "category", "value": {"type": "STRING", "strVal": "Stroke"}}
    ]}, "loopBehavior": "Default", "virtualPortID": 0},
    {"identifier": 0, "tag": 20, "name": "Width", "typeInfo": {"type": "FLOAT", "subtype": 2}, "defaultValue": {"type": "FLOAT", "floatVal": 0.0}, "editorData": {"type": "MAP", "mapVal": [
      {"key": "category", "value": {"type": "STRING", "strVal": "Stroke"}}
    ]}, "loopBehavior": "Default", "virtualPortID": 0},
    {"identifier": 0, "tag": 21, "name": "Start", "typeInfo": {"type": "FLOAT", "subtype": 6}, "defaultValue": {"type": "FLOAT", "floatVal": 0.0}, "editorData": {"type": "MAP", "mapVal": [
      {"key": "category", "value": {"type": "STRING", "strVal": "Stroke"}}
    ]}, "loopBehavior": "Default", "virtualPortID": 0},
    {"identifier": 0, "tag": 22, "name": "End", "typeInfo": {"type": "FLOAT", "subtype": 6}, "defaultValue": {"type": "FLOAT", "floatVal": 1.0}, "editorData": {"type": "MAP", "mapVal": [
      {"key": "category", "value": {"type": "STRING", "strVal": "Stroke"}}
    ]}, "loopBehavior": "Default", "virtualPortID": 0},
    {"identifier": 0, "tag": 27, "name": "Line Cap", "typeInfo": {"type": "INTEGER", "subtype": 2}, "defaultValue": {"type": "INTEGER", "intVal": 0}, "editorData": {"type": "MAP", "mapVal": [
      {"key": "category", "value": {"type": "STRING", "strVal": "Stroke"}},
      {"key": "enumOptions", "value": {"type": "ARRAY", "arrayVal": {"value": [{"type": "STRING", "strVal": "Butt"}, {"type": "STRING", "strVal": "Round"}, {"type": "STRING", "strVal": "Square"}]}}}
    ]}, "loopBehavior": "Default", "virtualPortID": 0},
    {"identifier": 0, "tag": 34, "name": "Line Join", "typeInfo": {"type": "INTEGER", "subtype": 2}, "defaultValue": {"type": "INTEGER", "intVal": 0}, "editorData": {"type": "MAP", "mapVal": [
      {"key": "category", "value": {"type": "STRING", "strVal": "Stroke"}},
      {"key": "enumOptions", "value": {"type": "ARRAY", "arrayVal": {"value": [{"type": "STRING", "strVal": "Miter"}, {"type": "STRING", "strVal": "Round"}, {"type": "STRING", "strVal": "Bevel"}]}}}
    ]}, "loopBehavior": "Default", "virtualPortID": 0},
    {"identifier": 0, "tag": 29, "name": "Position", "typeInfo": {"type": "INTEGER", "subtype": 2}, "defaultValue": {"type": "INTEGER", "intVal": 1}, "editorData": {"type": "MAP", "mapVal": [
      {"key": "category", "value": {"type": "STRING", "strVal": "Stroke"}},
      {"key": "enumOptions", "value": {"type": "ARRAY", "arrayVal": {"value": [{"type": "STRING", "strVal": "Inside"}, {"type": "STRING", "strVal": "Center"}, {"type": "STRING", "strVal": "Outside"}]}}}
    ]}, "loopBehavior": "Default", "virtualPortID": 0},
    {"identifier": 0, "tag": 160, "name": "Color", "typeInfo": {"type": "COLOR", "subtype": 1}, "defaultValue": {"type": "COLOR", "gradientColorVal": {"gradientStops": [{"position": 0.0, "color": {"x": 0.0, "y": 0.0, "z": 0.0, "w": 1.0}}], "type": "NONE", "startPosition": {"x": 0.0, "y": 0.0}, "endPosition": {"x": 1.0, "y": 1.0}, "ratio": 1}}, "editorData": {"type": "MAP", "mapVal": [
      {"key": "category", "value": {"type": "STRING", "strVal": "Shadow"}}
    ]}, "loopBehavior": "Default", "virtualPortID": 0},
    {"identifier": 0, "tag": 161, "name": "Opacity", "typeInfo": {"type": "FLOAT", "subtype": 6, "minimumValue": {"type": "FLOAT", "floatVal": 0.0}, "maximumValue": {"type": "FLOAT", "floatVal": 1.0}}, "defaultValue": {"type": "INTEGER", "intVal": 0}, "editorData": {"type": "MAP", "mapVal": [
      {"key": "category", "value": {"type": "STRING", "strVal": "Shadow"}}
    ]}, "loopBehavior": "Default", "virtualPortID": 0},
    {"identifier": 0, "tag": 163, "name": "Radius", "typeInfo": {"type": "FLOAT", "subtype": 0, "minimumValue": {"type": "INTEGER", "intVal": 0}}, "defaultValue": {"type": "INTEGER", "intVal": 1}, "editorData": {"type": "MAP", "mapVal": [
      {"key": "category", "value": {"type": "STRING", "strVal": "Shadow"}}
    ]}, "loopBehavior": "Default", "virtualPortID": 0},
    {"identifier": 0, "tag": 162, "name": "Offset", "typeInfo": {"type": "VEC2", "subtype": 1}, "defaultValue": {"type": "VEC2", "float2Val": {"x": 0.0, "y": 0.0}}, "editorData": {"type": "MAP", "mapVal": [
      {"key": "category", "value": {"type": "STRING", "strVal": "Shadow"}}
    ]}, "loopBehavior": "Default", "virtualPortID": 0},
    {"identifier": 0, "tag": 13, "name": "Scale", "typeInfo": {"type": "VEC3", "subtype": 6, "autoSentinelValue": {"type": "INTEGER", "intVal": -10000}, "dependencyVector": [0, 0, 0]}, "defaultValue": {"type": "VEC3", "float3Val": {"x": 1.0, "y": -10000.0, "z": -10000.0}}, "editorData": {"type": "MAP", "mapVal": [
      {"key": "category", "value": {"type": "STRING", "strVal": "Transform"}}
    ]}, "loopBehavior": "Default", "virtualPortID": 0},
    {"identifier": 0, "tag": 4, "name": "Rotation", "typeInfo": {"type": "VEC3", "subtype": 3}, "defaultValue": {"type": "VEC3", "float3Val": {"x": 0.0, "y": 0.0, "z": 0.0}}, "editorData": {"type": "MAP", "mapVal": [
      {"key": "category", "value": {"type": "STRING", "strVal": "Transform"}}
    ]}, "loopBehavior": "Default", "virtualPortID": 0},
    {"identifier": 0, "tag": 5, "name": "Pivot", "typeInfo": {"type": "VEC3", "subtype": 5}, "defaultValue": {"type": "VEC3", "float3Val": {"x": 0.5, "y": 0.5, "z": 0.0}}, "editorData": {"type": "MAP", "mapVal": [
      {"key": "category", "value": {"type": "STRING", "strVal": "Transform"}}
    ]}, "loopBehavior": "Default", "virtualPortID": 0},
    {"identifier": 0, "tag": 38, "name": "Blend Mode", "typeInfo": {"type": "INTEGER", "subtype": 2}, "defaultValue": {"type": "INTEGER", "intVal": 0}, "editorData": {"type": "MAP", "mapVal": [
      {"key": "category", "value": {"type": "STRING", "strVal": "Filters"}},
      {"key": "enumOptions", "value": {"type": "ARRAY", "arrayVal": {"value": [
        {"type": "STRING", "strVal": "Normal"}, {"type": "STRING", "strVal": "Darken"}, {"type": "STRING", "strVal": "Multiply"},
        {"type": "STRING", "strVal": "Color Burn"}, {"type": "STRING", "strVal": "Lighten"}, {"type": "STRING", "strVal": "Screen"},
        {"type": "STRING", "strVal": "Color Dodge"}, {"type": "STRING", "strVal": "Overlay"}, {"type": "STRING", "strVal": "Soft Light"},
        {"type": "STRING", "strVal": "Hard Light"}, {"type": "STRING", "strVal": "Difference"}, {"type": "STRING", "strVal": "Exclusion"},
        {"type": "STRING", "strVal": "Hue"}, {"type": "STRING", "strVal": "Saturation"}, {"type": "STRING", "strVal": "Color"},
        {"type": "STRING", "strVal": "Luminosity"}, {"type": "STRING", "strVal": "Plus Lighter"}, {"type": "STRING", "strVal": "Plus Darker"}
      ]}}}
    ]}, "loopBehavior": "Default", "virtualPortID": 0},
    {"identifier": 0, "tag": 39, "name": "Effects", "typeInfo": {"type": "LAYER_EFFECTS", "subtype": 0}, "defaultValue": {"type": "LAYER_EFFECTS", "layerEffectsVal": {}}, "editorData": {"type": "MAP", "mapVal": [
      {"key": "category", "value": {"type": "STRING", "strVal": "Filters"}}
    ]}, "loopBehavior": "Default", "virtualPortID": 0}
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
            {"key": "availableInComponentsOnly", "value": {"type": "BOOLEAN", "boolVal": true}},
            {"key": "category", "value": {"type": "STRING", "strVal": "Other"}}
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
  "title": "builtin.layer.sublayerPlaceholder instance",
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
      "const": "SUBLAYER_CONTAINER"
    },
    "prototype": {
      "const": "builtin.layer.sublayerPlaceholder"
    },
    "name": {
      "type": "string",
      "default": "Sublayer Container"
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
                  "key": "availableInComponentsOnly",
                  "value": {
                    "type": "BOOLEAN",
                    "boolVal": true
                  }
                },
                {
                  "key": "category",
                  "value": {
                    "type": "STRING",
                    "strVal": "Other"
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
              "description": "Shows or hides the container and every child layer placed in the component instance"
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
              "description": "Where the container sits inside the component, measured from its Anchor; ignored when a parent layout places it"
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
              "description": "`0 Relative, 1 Absolute`: whether the containing layer's layout places the container or its own Anchor and Position do"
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
              "description": "Width and height of the area the instance's children render in"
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
              "description": "Origin point on the container, pinned to the same point on its parent"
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
              "description": "Clips the instance's children to the container's bounds"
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
              "description": "`0 First On Top, 1 Last On Top`: which of the instance's children draws on top"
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
              "description": "Fill behind the children; transparent by default"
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
              "description": "Opacity of the container and everything in it, held to 0\u20131"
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
              "description": "Corner radius for top-left, top-right, bottom-left, bottom-right; auto corners copy another corner"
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
              "description": "Draws the rounded corners as smoothed curves"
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
              "description": "Turns on automatic layout of the instance's children"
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
              "description": "`0 Vertical, 1 Horizontal, 2 Grid`: how Layout arranges the children; Grid wraps onto new rows"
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
              "description": "Where Layout places the children inside the container"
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
              "description": "Gap Layout leaves between neighboring children"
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
              "description": "Inset from the container's top, right, bottom and left edges when Layout is on"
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
              "description": "Space kept around the container (top, right, bottom, left) when its parent's layout places it"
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
              "description": "When Layout is on, sizes auto-height child text from cap height to baseline"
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
              "description": "Stroke color of the container's border"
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
              "description": "Stroke width; 0 draws no border"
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
              "description": "Stroke start: where along the border the stroke begins"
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
              "description": "Stroke end: where along the border the stroke stops"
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
              "description": "`0 Butt, 1 Round, 2 Square`: stroke end shape"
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
              "description": "`0 Miter, 1 Round, 2 Bevel`: stroke corner shape"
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
              "description": "`0 Inside, 1 Center, 2 Outside`: stroke position relative to the container's edge"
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
              "description": "Shadow opacity, held to 0\u20131; 0 draws no shadow"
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
              "description": "Shadow offset from the container"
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
              "description": "Transform scale on X, Y and Z; auto Y and Z copy X"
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
              "description": "Point that Scale and Rotation turn around"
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
              "description": "`0 Normal, 1 Darken, 2 Multiply, 3 Color Burn, 4 Lighten, 5 Screen, 6 Color Dodge, 7 Overlay, 8 Soft Light, 9 Hard Light, 10 Difference, 11 Exclusion, 12 Hue, 13 Saturation, 14 Color, 15 Luminosity, 16 Plus Lighter, 17 Plus Darker`: how the container composites over what is behind it"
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
              "description": "Stack of image filter effects applied to the container's content"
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
