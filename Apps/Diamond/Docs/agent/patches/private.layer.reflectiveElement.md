---
name: Reflective Element
prototype: private.layer.reflectiveElement
category: Other
layer: true
container: true
stateful: false
deviceFunction: false
component: false
variableType: false
keywords: [liquid glass, glass, metaball, merge, blob, gooey, morph, sdf, signed distance field, shape, union, subtract, cutout, punch out, reflective, glass element]
aliases: []
shortcut: null
libraryTags: ["hidden"]
availableInComponentsOnly: false
---

## Short Description

A shape that adds to, or cuts from, a Reflective Container's merged liquid-glass surface.

## Pseudocode

```
reflectiveElement(frame, cornerRadius, operation, rotationZ, scaleXY) -> shape fed to parent Reflective Container's merged glass  // only direct children of a Reflective Container contribute; draws nothing itself
```

## Description

Reflective Element is a layer that defines one shape in a Reflective Container's merged liquid-glass surface. The container fuses all of its element shapes into a single glass silhouette, adding each shape (Union) or cutting it out (Subtract), so nearby elements blend together like metaballs. The element can hold its own child layers, such as an icon or label, which draw on top of the glass.

## Ports

### Inputs

| Name           | Type               | typeInfo                               | Default               | Loop           | Category  | Description | Tag |
|----------------|--------------------|----------------------------------------|-----------------------|----------------|-----------|-------------|-----|
| Enable         | Boolean            | `BOOLEAN`                              | true                  | Loop the Patch |           | When off, the element is removed from the render tree and drops out of the container's merged glass | 1   |
| Position       | Point 3D           | `VEC3` subtype 1 (Point 3D)            | (0, 0, 0)             | Loop the Patch |           | Where the element sits in its container; X and Y place its glass shape, Z only offsets the element's own layer | 2   |
| Position Type  | Position Type      | `INTEGER` subtype 3 (Position Type)    | 0                     | Loop the Patch |           | Whether the element places itself or the container's layout places it: 0 Relative, 1 Absolute | 30  |
| Z-Index        | Index              | `INTEGER`                              | 0                     | Loop the Patch |           | Stacking order among siblings; also the order the container receives its element shapes | 42  |
| Anchor         | Anchor             | `VEC2` subtype 5 (Anchor)              | (0, 0)                | Loop the Patch |           | Origin point on the element and on its container, locked together | 14  |
| Size           | Size               | `DIMENSION_VEC2`                       | (300, 300)            | Loop the Patch |           | Width and height of the element's glass shape and of its own layer | 3   |
| Clip Content   | Boolean            | `BOOLEAN`                              | true                  | Loop the Patch | Content   | Clips the element's child layers to its bounds and corner radius | 28  |
| Stack          | Enum               | `INTEGER` subtype 2 (Enum)             | 0                     | Loop the Patch | Content   | Stacking of the element's own child layers: 0 First On Top, 1 Last On Top | 41  |
| Opacity        | Progress           | `FLOAT` subtype 6 (Progress)           | 1                     | Loop the Patch |           | Opacity of the element's own layer and children; the glass shape it contributes does not fade | 7   |
| Radius         | Corner Radius      | `VEC4` subtype 13 (Corner Radius)      | (0, auto, auto, auto) | Loop the Patch |           | Corner radius; the glass shape uses the top-left value on all four corners | 24  |
| Operation      | Enum               | `INTEGER` subtype 2 (Enum)             | 0                     | Loop the Patch |           | How this shape combines into the container's merged glass: 0 Union, 1 Subtract | 179 |
| Scale          | Point 3D           | `VEC3` subtype 6 (Point 3D)            | (1, auto, auto)       | Loop the Patch | Transform | Scale about Pivot; X and Y also scale the glass shape, Z only the element's own layer | 13  |
| Rotation       | Rotation 3D        | `VEC3` subtype 3 (Rotation 3D)         | (0, 0, 0)             | Loop the Patch | Transform | Rotation about Pivot in degrees; only Z rotates the glass shape, X and Y only the element's own layer | 4   |
| Pivot          | Point 3D           | `VEC3` subtype 5 (Point 3D)            | (0.5, 0.5, 0)         | Loop the Patch | Transform | Transform origin for Scale and Rotation, for the element and its glass shape | 5   |
| Layout         | Boolean            | `BOOLEAN`                              | false                 | Loop the Patch | Layout    | Turns on layout for the element's own child layers | 408 |
| Direction      | Enum               | `INTEGER` subtype 2 (Enum)             | 0                     | Loop the Patch | Layout    | Layout direction for the element's children: 0 Vertical, 1 Horizontal, 2 Grid | 401 |
| Alignment      | Anchor             | `VEC2` subtype 5 (Anchor)              | (0, 0)                | Loop the Patch | Layout    | Where the element's laid-out children align inside it | 403 |
| Spacing        | Spacing            | `SPACING_VEC2`                         | (0, 0)                | Loop the Patch | Layout    | Gap between the element's laid-out children | 407 |
| Padding        | Edges              | `VEC4` subtype 12 (Edges)              | (0, 0, 0, 0)          | Loop the Patch | Layout    | Inset between the element's edges and its laid-out children | 406 |
| Margin         | Edges              | `VEC4` subtype 12 (Edges)              | (0, 0, 0, 0)          | Loop the Patch | Layout    | Space around the element when its container lays it out | 405 |
| Cap & Baseline | Boolean            | `BOOLEAN`                              | false                 | Loop the Patch | Layout    | Lays out the element's text children by cap height and baseline | 417 |
| Color          | Color (solid only) | `COLOR` subtype 1 (Color (solid only)) | rgba(0, 0, 0, 1)      | Loop the Patch | Shadow    | Shadow color | 160 |
| Opacity        | Progress           | `FLOAT` subtype 6 (Progress)           | 0                     | Loop the Patch | Shadow    | Shadow opacity; at 0 no shadow is drawn | 161 |
| Radius         | Number             | `FLOAT`                                | 1                     | Loop the Patch | Shadow    | Shadow blur radius | 163 |
| Offset         | Position           | `VEC2` subtype 1 (Position)            | (0, 0)                | Loop the Patch | Shadow    | Shadow offset in X and Y | 162 |
| Blend Mode     | Enum               | `INTEGER` subtype 2 (Enum)             | 0                     | Loop the Patch | Filters   | How the element's own layer composites over what is behind it: 0 Normal, 1 Darken, 2 Multiply, 3 Color Burn, 4 Lighten, 5 Screen, 6 Color Dodge, 7 Overlay, 8 Soft Light, 9 Hard Light, 10 Difference, 11 Exclusion, 12 Hue, 13 Saturation, 14 Color, 15 Luminosity, 16 Plus Lighter, 17 Plus Darker | 38  |
| Effects        | Layer Effects      | `LAYER_EFFECTS`                        | Empty                 | Loop the Patch | Filters   | Filters applied to the element's own layer and children, not to the glass | 39  |

## Port Notes

**Two audiences for the same ports.** The ports feed two things at once. The parent Reflective Container reads a subset to build the merged glass: Position X/Y, Size, Pivot, the top-left Radius value, Operation, Rotation Z and Scale X/Y. The element's own layer, which shows its child layers, takes all the usual layer properties: Opacity, Clip Content, every Radius corner, full 3D Rotation and Scale, Position Z, Shadow, Blend Mode and Effects. Opacity, Shadow, Blend Mode and Effects change only the element's layer, never the glass.

**Scale and Radius auto components.** Scale Y and Z follow Scale X while left on auto, so a Scale of 2 doubles the glass shape in both X and Y. Top-right and bottom-left follow top-left while on auto; bottom-right follows bottom-left. With the default, all four corners are 0.

**Operation** is read per element, so one container can mix Union and Subtract elements.

**Layout group.** Layout, Direction, Alignment, Spacing, Padding and Cap & Baseline arrange the element's own child layers inside it. Margin and Position Type apply when the element is the one being laid out by its container.

## How It Works

A Reflective Element draws no glass of its own. When it is a direct child of a Reflective Container, the container collects every enabled Reflective Element child and passes one shape per element to a single shared glass surface. Shapes that overlap or sit close together melt into one blob. How far they reach toward each other is set on the container (Smoothness), not here.

Each shape is a rounded rectangle at the element's frame. The frame is computed from Position, Size, Anchor and Pivot and is in the container's coordinate space. The glass corners always use the continuous curve style, and all four take the element's top-left Radius value. For example, Radius (24, 8, 8, 8) gives the element's own layer a 24-point top-left corner and 8-point other corners, but its glass shape has 24-point corners all round. The element's own layer also uses continuous corners.

Only the flat, in-plane transform carries into the glass: Rotation Z and Scale X/Y, composed about Pivot (rotation first, then scale). Rotation X/Y, Scale Z and Position Z still transform the element's own layer and its children, but the glass shape ignores them. Tilting an element in 3D separates its content from its glass outline.

Operation 0 (Union) adds the shape into the merged glass. Operation 1 (Subtract) cuts the shape out of it. A value of 0 or below, or a value past the operations the glass supports, is treated as Union. The container receives shapes in its render order, which follows Z-Index and the container's Stack setting. The code that combines them is not in source, so whether order changes a Subtract result is unknown.

The element is a container in the editor. Images, text or other layers can go inside it, and they render on top of the container's glass, which is installed beneath all of the container's children. These child layers are not glass. They follow the element's Opacity, Clip Content, corner radius, Blend Mode and Effects. Elements nested inside another element do not add shapes to the container. Only the container's direct children count.

Shadow belongs to the element's own layer and follows the element's own rounded rectangle, not the merged glass outline. When the element has child layers, the shadow is cast from those children instead. Shadow Opacity defaults to 0, so no shadow appears until you raise it.

A Reflective Container keeps only its Reflective Element children. Any other layer placed directly inside a container is dropped from the render output and never draws. Outside a container, a Reflective Element renders as an ordinary invisible layer that shows its children and contributes no glass.

Looping any input creates one element per loop index. Inside a container, each one adds its own shape. A loop index with Enable off drops out of the glass.

The glass only appears on macOS 26 and iOS 26 or later. On earlier versions the container builds no glass, and elements show only their children.

## Examples

- **Morphing tab indicator** - Animate one element's Position between tab slots inside a container with a second fixed element, so the glass pill stretches and merges as it passes
- **Merging glass buttons** - Place two round elements in a container and drive their Position X together on hover so they fuse into one capsule
- **Glass ring** - Stack a large Union element with a smaller centered Subtract element to cut a hole through the glass
- **Looped toolbar** - Loop an element's Position over a list of offsets to make one glass blob per toolbar item, all sharing the container's material
- **Icon on glass** - Put an Image File layer inside an element so the icon sits on top of that element's glass shape and moves with it
- **Squash and stretch** - Spring Scale X and Y on an element so its glass shape bulges and blends into its neighbours
- **Rotating glass card** - Animate Rotation Z so both the card's content and its glass outline turn together around Pivot

## Notes

- The `hidden` library tag keeps Reflective Element out of the patch picker.
- It only works as a direct child of a Reflective Container. The container's Smoothness, Gaussian Radius, Background tint and Props control the glass look. The element controls only its shape.
- The standalone Reflective Layer draws its own single glass rectangle and does not merge with Reflective Elements.
- The glass needs macOS 26 / iOS 26 or later, and only the Apple renderers build it. Diamond's cross-platform drawing renderer has no drawing for this layer type.
- The element never counts as an occluder, so it never culls the layers behind it.

## JavaScript

```javascript
// What a Reflective Container reads from each direct Reflective Element child.
function elementShape(el) {
  const w = el.size.width, h = el.size.height;
  const shape = {
    x: el.origin.x - el.pivot.x * w,       // top-left in container space
    y: el.origin.y - el.pivot.y * h,
    w, h,
    corner: el.radius.topLeft,             // one radius for all four glass corners
    pivot: { x: el.pivot.x, y: el.pivot.y },
    operation: el.operation,               // 0 union, 1 subtract
  };
  // Only the in-plane transform reaches the glass.
  if (el.rotation.z !== 0 || el.scale.x !== 1 || el.scale.y !== 1) {
    shape.transform = { rotateZDeg: el.rotation.z, scaleX: el.scale.x, scaleY: el.scale.y };
  }
  return shape;
}

function containerGlassShapes(container) {
  return container.children                // already in render order
    .filter((c) => c.enabled && c.type === "reflectiveElement")
    .map(elementShape);                    // nested elements are not visited
}
// The shared glass then smooth-unions the shapes (subtracting where operation is 1).
```

## Swift

```swift
import SwiftUI

// Closest public analogy (iOS 26 / macOS 26): glass shapes inside one container merge.
// Subtract has no public SwiftUI equivalent.
struct GlassPair: View {
    @State private var offset: CGFloat = 0

    var body: some View {
        GlassEffectContainer(spacing: 40) {          // ~ container Smoothness
            HStack(spacing: 0) {
                Image(systemName: "star")             // child layer on top of the glass
                    .frame(width: 64, height: 64)
                    .glassEffect(.regular, in: .rect(cornerRadius: 24))   // one element
                Color.clear
                    .frame(width: 64, height: 64)
                    .glassEffect(.regular, in: .rect(cornerRadius: 24))   // another element
                    .offset(x: offset)                // moving apart/together merges the glass
                    .rotationEffect(.degrees(0))      // only in-plane rotation affects the shape
            }
        }
    }
}
```

## Sample

```json
{
  "identifier": 2407343795661515364,
  "builtin": "PRIVATE_REFLECTIVE_ELEMENT",
  "prototype": "private.layer.reflectiveElement",
  "layerHierarchy": {
    "identifier": 0
  },
  "name": "Reflective Element",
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
      "tag": 42,
      "name": "Z-Index",
      "typeInfo": {"type": "INTEGER", "subtype": 0},
      "defaultValue": {"type": "INTEGER", "intVal": 0},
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
      "tag": 179,
      "name": "Operation",
      "typeInfo": {"type": "INTEGER", "subtype": 2},
      "defaultValue": {"type": "INTEGER", "intVal": 0},
      "editorData": {"type": "MAP", "mapVal": [
        {"key": "enumOptions", "value": {"type": "ARRAY", "arrayVal": {"value": [
          {"type": "STRING", "strVal": "Union"},
          {"type": "STRING", "strVal": "Subtract"}
        ]}}}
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
      "tag": 160,
      "name": "Color",
      "typeInfo": {"type": "COLOR", "subtype": 1},
      "defaultValue": {"type": "COLOR", "gradientColorVal": {
        "gradientStops": [
          {"position": 0.0, "color": {"x": 0.0, "y": 0.0, "z": 0.0, "w": 1.0}}
        ],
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
            {"key": "category", "value": {"type": "STRING", "strVal": "Other"}},
            {"key": "tags", "value": {"type": "ARRAY", "arrayVal": {"value": [
              {"type": "STRING", "strVal": "hidden"}
            ]}}}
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
  "title": "private.layer.reflectiveElement instance",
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
      "const": "PRIVATE_REFLECTIVE_ELEMENT"
    },
    "prototype": {
      "const": "private.layer.reflectiveElement"
    },
    "name": {
      "type": "string",
      "default": "Reflective Element"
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
              "description": "When off, the element is removed from the render tree and drops out of the container's merged glass"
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
              "description": "Where the element sits in its container; X and Y place its glass shape, Z only offsets the element's own layer"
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
              "description": "Whether the element places itself or the container's layout places it: 0 Relative, 1 Absolute"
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
              "const": "Z-Index",
              "description": "Stacking order among siblings; also the order the container receives its element shapes"
            },
            "typeInfo": {
              "type": "object",
              "required": [
                "type"
              ],
              "properties": {
                "type": {
                  "const": "INTEGER"
                },
                "subtype": {
                  "const": 0
                }
              }
            },
            "tag": {
              "const": 42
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
              "description": "Origin point on the element and on its container, locked together"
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
              "description": "Width and height of the element's glass shape and of its own layer"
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
              "const": "Clip Content",
              "description": "Clips the element's child layers to its bounds and corner radius"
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
              "description": "Stacking of the element's own child layers: 0 First On Top, 1 Last On Top"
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
              "const": "Opacity",
              "description": "Opacity of the element's own layer and children; the glass shape it contributes does not fade"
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
              "description": "Corner radius; the glass shape uses the top-left value on all four corners"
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
              "const": "Operation",
              "description": "How this shape combines into the container's merged glass: 0 Union, 1 Subtract"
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
              "const": 179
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
              "description": "Scale about Pivot; X and Y also scale the glass shape, Z only the element's own layer"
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
              "description": "Rotation about Pivot in degrees; only Z rotates the glass shape, X and Y only the element's own layer"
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
              "description": "Transform origin for Scale and Rotation, for the element and its glass shape"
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
              "const": "Layout",
              "description": "Turns on layout for the element's own child layers"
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
              "description": "Layout direction for the element's children: 0 Vertical, 1 Horizontal, 2 Grid"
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
              "description": "Where the element's laid-out children align inside it"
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
              "description": "Gap between the element's laid-out children"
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
              "description": "Inset between the element's edges and its laid-out children"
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
              "description": "Space around the element when its container lays it out"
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
              "description": "Lays out the element's text children by cap height and baseline"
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
              "description": "Shadow opacity; at 0 no shadow is drawn"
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
              "description": "Shadow offset in X and Y"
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
              "const": "Blend Mode",
              "description": "How the element's own layer composites over what is behind it: 0 Normal, 1 Darken, 2 Multiply, 3 Color Burn, 4 Lighten, 5 Screen, 6 Color Dodge, 7 Overlay, 8 Soft Light, 9 Hard Light, 10 Difference, 11 Exclusion, 12 Hue, 13 Saturation, 14 Color, 15 Luminosity, 16 Plus Lighter, 17 Plus Darker"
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
              "description": "Filters applied to the element's own layer and children, not to the glass"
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
      "minItems": 27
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
