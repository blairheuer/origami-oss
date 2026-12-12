---
name: Shader
prototype: builtin.layer.shader
category: Basics
layer: true
container: false
stateful: false
deviceFunction: false
component: false
variableType: false
keywords: [shader, sksl, fragment shader, metal, gpu, glsl, pixel shader, uniforms, procedural, generative, custom effect, iResolution, iImage1, post-processing, filter, gradient, noise]
aliases: []
shortcut: null
libraryTags: []
availableInComponentsOnly: false
---

## Short Description

Draw any pixel effect with your own GPU shader code, driven by live inputs.

## Pseudocode

```
shaderLayer(sksl, uniforms..., children) -> Size rect where pixel = main(fragCoord)  // iResolution = size in px; children reach the shader only as iImage1
```

## Description

The Shader layer fills a rectangle with the output of a custom SKSL fragment shader you write in the shader editor. Each `uniform` the code declares becomes a live input (number, vector, index or color) that you can wire up and animate. The layer's child layers can be passed into the shader as an image (`iImage1`) for post-processing. It takes the standard layer position, size and transform inputs.

## Ports

### Inputs

| Name               | Type               | typeInfo                               | Default                                                                                                                                                                                                                                                   | Loop           | Category  | Description | Tag   |
|--------------------|--------------------|----------------------------------------|-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|----------------|-----------|-------------|-------|
| Enable             | Boolean            | `BOOLEAN`                              | true                                                                                                                                                                                                                                                      | Loop the Patch |           | Whether this layer, and the child layers it samples, exist on the canvas | 1     |
| Position           | Point 3D           | `VEC3` subtype 1 (Point 3D)            | (0, 0, 0)                                                                                                                                                                                                                                                 | Loop the Patch |           | Where the layer sits (x, y) and its depth (z) | 2     |
| Position Type      | Position Type      | `INTEGER` subtype 3 (Position Type)    | 0                                                                                                                                                                                                                                                         | Loop the Patch |           | 0 Relative, 1 Absolute: inside a layout parent, whether that parent places the layer or its own Position and Anchor do | 30    |
| Size               | Size               | `DIMENSION_VEC2`                       | (300, 300)                                                                                                                                                                                                                                                | Loop the Patch |           | Width and height of the rectangle the shader fills, which also sets iResolution | 3     |
| Anchor             | Anchor             | `VEC2` subtype 5 (Anchor)              | (0, 0)                                                                                                                                                                                                                                                    | Loop the Patch |           | Origin point on the layer and on its parent, locked together | 14    |
| Opacity            | Progress           | `FLOAT` subtype 6 (Progress)           | 1                                                                                                                                                                                                                                                         | Loop the Patch |           | Overall layer transparency (Core Animation renderer only) | 7     |
| Radius             | Corner Radius      | `VEC4` subtype 13 (Corner Radius)      | (0, auto, auto, auto)                                                                                                                                                                                                                                     | Loop the Patch |           | Corner rounding; auto corners copy the first value (Core Animation renderer only) | 24    |
| Smoothing          | Boolean            | `BOOLEAN`                              | false                                                                                                                                                                                                                                                     | Loop the Patch |           | Continuous (smoothed) curves on rounded corners (Core Animation renderer only) | 40    |
| _skslShaderSource  | Text               | `STRING`                               | `"// SKSL Shader\n// Standard uniforms:\n//   iResolution = Layer size in pixels (width, height, 0)\n\nhalf4 main(float2 fragCoord) {\n  // Normalize coordinates to 0-1 range\n  float2 uv = fragCoord/iResolution.xy;\n  return half4(uv, 0, 1);\n}\n"` | Loop the Patch |           | The SKSL shader code: `main(fragCoord)` returns each pixel's color. Hidden; edited in the shader editor | 14001 |
| _metalShaderSource | Text               | `STRING`                               | `""`                                                                                                                                                                                                                                                      | Loop the Patch |           | Metal translation of the SKSL, written by the editor on each successful compile; what the Core Animation renderer runs. Hidden | 14002 |
| _shaderUniforms    | Text               | `STRING`                               | `""`                                                                                                                                                                                                                                                      | Loop the Patch |           | JSON list of the shader's uniforms, written by the editor; ties each Uniforms input to its uniform name. Hidden | 14003 |
| Margin             | Edges              | `VEC4` subtype 12 (Edges)              | (0, 0, 0, 0)                                                                                                                                                                                                                                              | Loop the Patch | Layout    | Space kept around the layer when a layout parent places it (Relative only) | 405   |
| Color              | Color              | `COLOR`                                | rgba(0, 0, 0, 1)                                                                                                                                                                                                                                          | Loop the Patch | Stroke    | Stroke color; has no effect on this layer | 18    |
| Width              | Number             | `FLOAT` subtype 2 (Number)             | 0                                                                                                                                                                                                                                                         | Loop the Patch | Stroke    | Stroke width; has no effect on this layer | 20    |
| Start              | Progress           | `FLOAT` subtype 6 (Progress)           | 0                                                                                                                                                                                                                                                         | Loop the Patch | Stroke    | Stroke start; has no effect on this layer | 21    |
| End                | Progress           | `FLOAT` subtype 6 (Progress)           | 1                                                                                                                                                                                                                                                         | Loop the Patch | Stroke    | Stroke end; has no effect on this layer | 22    |
| Line Cap           | Enum               | `INTEGER` subtype 2 (Enum)             | 0                                                                                                                                                                                                                                                         | Loop the Patch | Stroke    | Stroke line cap, 0 Butt, 1 Round, 2 Square; has no effect on this layer | 27    |
| Line Join          | Enum               | `INTEGER` subtype 2 (Enum)             | 0                                                                                                                                                                                                                                                         | Loop the Patch | Stroke    | Stroke line join, 0 Miter, 1 Round, 2 Bevel; has no effect on this layer | 34    |
| Position           | Enum               | `INTEGER` subtype 2 (Enum)             | 1                                                                                                                                                                                                                                                         | Loop the Patch | Stroke    | Stroke position, 0 Inside, 1 Center, 2 Outside; has no effect on this layer | 29    |
| Color              | Color (solid only) | `COLOR` subtype 1 (Color (solid only)) | rgba(0, 0, 0, 1)                                                                                                                                                                                                                                          | Loop the Patch | Shadow    | Shadow color; has no effect on this layer | 160   |
| Opacity            | Progress           | `FLOAT` subtype 6 (Progress)           | 0                                                                                                                                                                                                                                                         | Loop the Patch | Shadow    | Shadow opacity; has no effect on this layer | 161   |
| Radius             | Number             | `FLOAT`                                | 1                                                                                                                                                                                                                                                         | Loop the Patch | Shadow    | Shadow blur radius; has no effect on this layer | 163   |
| Offset             | Position           | `VEC2` subtype 1 (Position)            | (0, 0)                                                                                                                                                                                                                                                    | Loop the Patch | Shadow    | Shadow offset; has no effect on this layer | 162   |
| Scale              | Point 3D           | `VEC3` subtype 6 (Point 3D)            | (1, auto, auto)                                                                                                                                                                                                                                           | Loop the Patch | Transform | Transform scale per axis; auto Y and Z copy X | 13    |
| Rotation           | Rotation 3D        | `VEC3` subtype 3 (Rotation 3D)         | (0, 0, 0)                                                                                                                                                                                                                                                 | Loop the Patch | Transform | Transform rotation around X, Y and Z | 4     |
| Pivot              | Point 3D           | `VEC3` subtype 5 (Point 3D)            | (0.5, 0.5, 0)                                                                                                                                                                                                                                             | Loop the Patch | Transform | Transform origin for Rotation and Scale | 5     |
| Blend Mode         | Enum               | `INTEGER` subtype 2 (Enum)             | 0                                                                                                                                                                                                                                                         | Loop the Patch | Filters   | How the layer composites onto what is behind it (Core Animation renderer only): 0 Normal, 1 Darken, 2 Multiply, 3 Color Burn, 4 Lighten, 5 Screen, 6 Color Dodge, 7 Overlay, 8 Soft Light, 9 Hard Light, 10 Difference, 11 Exclusion, 12 Hue, 13 Saturation, 14 Color, 15 Luminosity, 16 Plus Lighter, 17 Plus Darker | 38    |
| Effects            | Layer Effects      | `LAYER_EFFECTS`                        | Empty                                                                                                                                                                                                                                                     | Loop the Patch | Filters   | Layer effects applied to the rendered layer (Core Animation renderer only) | 39    |

## Port Notes

**Uniform inputs are generated from the code.** Each data `uniform` the SKSL declares becomes an input in a "Uniforms" group. The inputs are rebuilt every time the source compiles successfully in the shader editor. They sit after Margin and before the Stroke group, in declaration order. Their tags run 14100 + the uniform's index. Connections are kept by position on recompile: the first uniform input keeps its wires even if the first uniform is renamed or retyped. The uniform type sets the input type:

| SKSL uniform | Input type |
|---|---|
| `float`, `half` | Number |
| `float2`, `half2`, `int2` | 2D vector |
| `float3`, `half3`, `int3` | Point 3D |
| `float4`, `half4`, `int4` | Point 4D |
| `layout(color) float4` / `half4` | Color (solid only) |
| `int` | Index |
| `float2x2` … `half4x4` | JSON |
| `shader`, `colorFilter`, `blender` | no input |

A new uniform input starts at zero. Point 4D starts at (0, 0, 0, 1) and a color at opaque white. An `//@origami default: …` comment on the line above the uniform overrides that starting value, e.g. `//@origami default: 0.04` or `//@origami default: [1, 0.5, 0]`. The comment's `min:`, `max:` and `type:` keys are parsed and stored, but they do not change the generated input. A color input passes only its first color stop to the shader.

**Built-ins are never inputs.** `iResolution` (the layer's size in pixels: width, height, 0) is always filled in by the renderer, and declaring it yourself does not create an input. `iImage1` is a picture of this layer's child layers (see How It Works).

**The three underscore inputs are one bundle.** The shader editor writes `_skslShaderSource`, `_metalShaderSource` and `_shaderUniforms` together. They are hidden on the patch, and the inspector shows a shader-code row first instead. If the code fails to compile, the editor still stores the SKSL but writes empty Metal and an empty uniforms list. It leaves the existing uniform inputs in place, but their values stop reaching the shader until the code compiles again.

**Stroke and Shadow are inert.** The layer carries the standard Stroke (7) and Shadow (4) inputs, but the engine never applies them to a Shader layer, so no renderer draws a stroke or shadow for it.

## How It Works

The Shader layer has no outputs and no evaluation step of its own. Its inputs are read straight into the layer that gets drawn. The patch remembers nothing between frames.

**Drawing.** The layer is a rectangle at Size, placed by Position, Anchor and Position Type like any other layer. Every pixel in it is colored by the shader's `main(float2 fragCoord)`. `iResolution` is that rectangle in pixels (points × screen scale), so the default code, `uv = fragCoord / iResolution.xy`, sets red from 0 to 1 along x and green from 0 to 1 along y, with blue 0 and full opacity. Rotation, Scale, Pivot and Position z transform the drawn rectangle on both renderers.

**Two renderers, two shader sources.** The Core Animation renderer (Mac app) runs `_metalShaderSource`. The Skia renderer compiles `_skslShaderSource` itself.
- Core Animation also applies Opacity, Radius, Smoothing, Blend Mode and Effects.
- The Skia renderer ignores all five. Its layer always draws fully opaque with square corners, unless the shader itself returns transparency.

**Before the code is applied.** A freshly placed Shader has an empty Metal source. Nothing fills it in until its code has been applied once through the shader editor. Until then, the Core Animation renderer draws a transparent layer, while the Skia renderer already draws the default gradient from the SKSL. When the renderer's frame number is 1 (the renderer's own frame count, not each new layer's first frame), the Skia renderer skips drawing Shader layers so that uniform values can arrive, then draws from the next frame.

**Errors.**
- In the shader editor, a compile error is reported as `Line N: message` for each error. An empty source counts as an error ("Empty shader source").
- On the Core Animation renderer, an empty Metal source draws transparent. If the generated Metal fails to compile, the layer shows an error overlay.
- On the Skia renderer, an empty SKSL source draws nothing, and SKSL that fails to compile draws a solid opaque blue rectangle in the layer's place.

**Child layers become an image input.** In the Layers list a Shader can hold child layers, like a Group. They are never drawn on their own. If the SKSL text contains `iImage1` anywhere, the children are rendered off-screen at the layer's size, and the result is passed to the shader as `uniform shader iImage1`. The declaration is added automatically, and you sample it with `iImage1.eval(fragCoord)`. The check is a plain text search, so even a comment mentioning `iImage1` switches it on. Without `iImage1` in the code, the children are invisible. When a child changes or is removed, the image is refreshed. With no children, the Core Animation renderer passes a 1×1 transparent image.

**Uniform values.** Each Uniforms input is read for the layer every time it changes. Its value is sent to the shader under the matching uniform name, in declaration order:
- Number → float
- Index → int on Core Animation; the Skia renderer sends it as a float
- 2D vector, Point 3D, Point 4D → 2, 3 or 4 floats
- Color → the first color stop as 4 floats

If the number of uniforms changes after a recompile, previously sent values are dropped and re-read from the inputs.

**Loops.** Feeding a loop into any input makes one copy of the layer per loop index. Each copy reads its own item, and a shorter loop wraps around. An Enable loop of `[true, false, true]` keeps copies 0 and 2. A loop of shader sources gives each copy different code.

**Layout.** Margin and Position Type matter only when the Shader sits in a parent with layout on. With Relative (0) the parent places the layer and Margin pads it. With Absolute (1) the layer's own Position and Anchor place it and Margin is cleared. The Shader has no layout controls of its own for arranging its children.

## Examples

- **Animated gradient background** - Declare `uniform float time`, connect a Time patch, and shift hues across `fragCoord / iResolution.xy`
- **Procedural noise texture** - Write a noise function in SKSL and expose `scale` and `contrast` uniforms with `//@origami default:` starting values
- **Ripple on tap** - Pass a tap position into a `float2 center` uniform and drive a `float progress` uniform with a Classic Animation started by an Interaction patch
- **Brand-colored pattern** - Declare `layout(color) uniform half4 tint` to get a color picker input, then multiply it into a stripe or dot pattern
- **Post-process a card** - Put a Rectangle and text inside the Shader layer, sample `iImage1.eval(fragCoord)`, and apply pixelation, chromatic offset or a vignette
- **Looped tiles** - Feed a loop into a uniform input so each copy of the layer renders the same shader with a different seed
- **Loading shimmer** - Sweep a bright band across the layer with a `progress` uniform driven by a repeating animation

## Notes

- Stroke and Shadow inputs are shown but never applied to this layer. For a stroke or shadow, put the Shader inside a Group and style the Group, or draw the edge in the shader code.
- Opacity, Radius, Smoothing, Blend Mode and Effects take effect only on the Core Animation renderer. The Skia renderer draws the shader as a plain opaque rectangle.
- Child layers are visible only through `iImage1`. A Shader with children whose code never mentions `iImage1` shows only the shader output.
- Writing code and generating uniform inputs happen in the shader editor (which can also generate code from a prompt) in the Mac app's Studio build. The patch's own inputs never expose the code directly.
- Matrix uniforms (`float2x2`–`half4x4`) become JSON inputs. Neither renderer's uniform upload has a matrix case. Both send at most 4 floats from a JSON array, so a 3×3 or 4×4 matrix uniform can't be filled. Child-effect uniforms (`shader`, `colorFilter`, `blender`) other than `iImage1` get no input.
- When an internal preference for z-index is on, the prototype also has a z-index input between Position Type and Size. The tables above show the standard set.
- Related layers: Group (arranges and styles children), Rectangle (a plain filled shape with working stroke and shadow).

## JavaScript

```javascript
// The Shader layer is a WebGL-style full-rect fragment pass.
// Origami supplies iResolution; each declared uniform becomes a patch input.
function renderShaderLayer(ctx, layer, uniforms, childrenCanvas) {
  const { width, height } = layer.sizeInPixels;          // points * screen scale
  const iResolution = [width, height, 0];
  const usesImage = layer.sksl.includes("iImage1");      // plain text search
  const iImage1 = usesImage ? childrenCanvas : null;     // children drawn only via the shader

  const img = ctx.createImageData(width, height);
  for (let y = 0; y < height; y++) {
    for (let x = 0; x < width; x++) {
      const fragCoord = [x + 0.5, y + 0.5];
      const [r, g, b, a] = layer.main(fragCoord, { iResolution, iImage1, ...uniforms });
      const i = (y * width + x) * 4;
      img.data.set([r * 255, g * 255, b * 255, a * 255], i);
    }
  }
  ctx.putImageData(img, layer.x, layer.y);
}

// The default shader: a 0..1 UV gradient (red across, green down)
const defaultMain = ([fx, fy], { iResolution }) =>
  [fx / iResolution[0], fy / iResolution[1], 0, 1];
```

## Swift

```swift
import SwiftUI

// Closest SwiftUI equivalent: a Metal [[stitchable]] shader applied to a view.
// Uniform inputs map to Shader arguments; iImage1 maps to .layerEffect's layer.
struct ShaderLayerView: View {
    var time: Float          // a "Uniforms" input, e.g. driven by a Time patch
    var tint: Color          // layout(color) uniform -> Color (solid only) input

    var body: some View {
        // No child layers: fill the rect from fragCoord alone (like colorEffect)
        Rectangle()
            .frame(width: 300, height: 300)            // Size; iResolution = size in pixels
            .colorEffect(ShaderLibrary.gradient(.float(time), .color(tint)))
    }
}

struct PostProcessView: View {
    var body: some View {
        // Child layers sampled through iImage1 ~ layerEffect sampling the view's layer
        CardContent()
            .frame(width: 300, height: 300)
            .layerEffect(ShaderLibrary.pixelate(.float(8)), maxSampleOffset: .zero)
    }
}
```

## Sample

```json
{
  "identifier": 8574367372296400755,
  "builtin": "SHADER_LAYER",
  "prototype": "builtin.layer.shader",
  "layerHierarchy": {
    "identifier": 0
  },
  "name": "Shader",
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
      "defaultValue": {"type": "DIMENSION_VEC2", "dimensionVec2Val": {"x": {"type": "FIXED", "value": 300.0}, "y": {"type": "FIXED", "value": 300.0}}},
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
      "tag": 7,
      "name": "Opacity",
      "typeInfo": {"type": "FLOAT", "subtype": 6, "minimumValue": {"type": "FLOAT", "floatVal": 0.0}, "maximumValue": {"type": "FLOAT", "floatVal": 1.0}},
      "defaultValue": {"type": "FLOAT", "floatVal": 1.0},
      "editorData": {"type": "MAP", "mapVal": []},
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 24,
      "name": "Radius",
      "typeInfo": {"type": "VEC4", "subtype": 13, "autoSentinelValue": {"type": "INTEGER", "intVal": -10000}, "dependencyVector": [0, 0, 0, 2]},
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
      "tag": 14001,
      "name": "_skslShaderSource",
      "typeInfo": {"type": "STRING", "subtype": 0},
      "defaultValue": {"type": "STRING", "strVal": "// SKSL Shader\n// Standard uniforms:\n//   iResolution = Layer size in pixels (width, height, 0)\n\nhalf4 main(float2 fragCoord) {\n  // Normalize coordinates to 0-1 range\n  float2 uv = fragCoord/iResolution.xy;\n  return half4(uv, 0, 1);\n}\n"},
      "editorData": {"type": "MAP", "mapVal": [{"key": "hidden", "value": {"type": "BOOLEAN", "boolVal": true}}]},
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 14002,
      "name": "_metalShaderSource",
      "typeInfo": {"type": "STRING", "subtype": 0},
      "defaultValue": {"type": "STRING", "strVal": ""},
      "editorData": {"type": "MAP", "mapVal": [{"key": "hidden", "value": {"type": "BOOLEAN", "boolVal": true}}]},
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 14003,
      "name": "_shaderUniforms",
      "typeInfo": {"type": "STRING", "subtype": 0},
      "defaultValue": {"type": "STRING", "strVal": ""},
      "editorData": {"type": "MAP", "mapVal": [{"key": "hidden", "value": {"type": "BOOLEAN", "boolVal": true}}]},
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 405,
      "name": "Margin",
      "typeInfo": {"type": "VEC4", "subtype": 12},
      "defaultValue": {"type": "VEC4", "float4Val": {"x": 0.0, "y": 0.0, "z": 0.0, "w": 0.0}},
      "editorData": {"type": "MAP", "mapVal": [{"key": "category", "value": {"type": "STRING", "strVal": "Layout"}}]},
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 18,
      "name": "Color",
      "typeInfo": {"type": "COLOR", "subtype": 0},
      "defaultValue": {"type": "COLOR", "gradientColorVal": {"gradientStops": [{"position": 0.0, "color": {"x": 0.0, "y": 0.0, "z": 0.0, "w": 1.0}}], "type": "NONE", "startPosition": {"x": 0.0, "y": 0.0}, "endPosition": {"x": 1.0, "y": 1.0}, "ratio": 1}},
      "editorData": {"type": "MAP", "mapVal": [{"key": "category", "value": {"type": "STRING", "strVal": "Stroke"}}]},
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 20,
      "name": "Width",
      "typeInfo": {"type": "FLOAT", "subtype": 2},
      "defaultValue": {"type": "FLOAT", "floatVal": 0.0},
      "editorData": {"type": "MAP", "mapVal": [{"key": "category", "value": {"type": "STRING", "strVal": "Stroke"}}]},
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 21,
      "name": "Start",
      "typeInfo": {"type": "FLOAT", "subtype": 6},
      "defaultValue": {"type": "FLOAT", "floatVal": 0.0},
      "editorData": {"type": "MAP", "mapVal": [{"key": "category", "value": {"type": "STRING", "strVal": "Stroke"}}]},
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 22,
      "name": "End",
      "typeInfo": {"type": "FLOAT", "subtype": 6},
      "defaultValue": {"type": "FLOAT", "floatVal": 1.0},
      "editorData": {"type": "MAP", "mapVal": [{"key": "category", "value": {"type": "STRING", "strVal": "Stroke"}}]},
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
      "defaultValue": {"type": "COLOR", "gradientColorVal": {"gradientStops": [{"position": 0.0, "color": {"x": 0.0, "y": 0.0, "z": 0.0, "w": 1.0}}], "type": "NONE", "startPosition": {"x": 0.0, "y": 0.0}, "endPosition": {"x": 1.0, "y": 1.0}, "ratio": 1}},
      "editorData": {"type": "MAP", "mapVal": [{"key": "category", "value": {"type": "STRING", "strVal": "Shadow"}}]},
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 161,
      "name": "Opacity",
      "typeInfo": {"type": "FLOAT", "subtype": 6, "minimumValue": {"type": "FLOAT", "floatVal": 0.0}, "maximumValue": {"type": "FLOAT", "floatVal": 1.0}},
      "defaultValue": {"type": "INTEGER", "intVal": 0},
      "editorData": {"type": "MAP", "mapVal": [{"key": "category", "value": {"type": "STRING", "strVal": "Shadow"}}]},
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 163,
      "name": "Radius",
      "typeInfo": {"type": "FLOAT", "subtype": 0, "minimumValue": {"type": "INTEGER", "intVal": 0}},
      "defaultValue": {"type": "INTEGER", "intVal": 1},
      "editorData": {"type": "MAP", "mapVal": [{"key": "category", "value": {"type": "STRING", "strVal": "Shadow"}}]},
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 162,
      "name": "Offset",
      "typeInfo": {"type": "VEC2", "subtype": 1},
      "defaultValue": {"type": "VEC2", "float2Val": {"x": 0.0, "y": 0.0}},
      "editorData": {"type": "MAP", "mapVal": [{"key": "category", "value": {"type": "STRING", "strVal": "Shadow"}}]},
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 13,
      "name": "Scale",
      "typeInfo": {"type": "VEC3", "subtype": 6, "autoSentinelValue": {"type": "INTEGER", "intVal": -10000}, "dependencyVector": [0, 0, 0]},
      "defaultValue": {"type": "VEC3", "float3Val": {"x": 1.0, "y": -10000.0, "z": -10000.0}},
      "editorData": {"type": "MAP", "mapVal": [{"key": "category", "value": {"type": "STRING", "strVal": "Transform"}}]},
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 4,
      "name": "Rotation",
      "typeInfo": {"type": "VEC3", "subtype": 3},
      "defaultValue": {"type": "VEC3", "float3Val": {"x": 0.0, "y": 0.0, "z": 0.0}},
      "editorData": {"type": "MAP", "mapVal": [{"key": "category", "value": {"type": "STRING", "strVal": "Transform"}}]},
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 5,
      "name": "Pivot",
      "typeInfo": {"type": "VEC3", "subtype": 5},
      "defaultValue": {"type": "VEC3", "float3Val": {"x": 0.5, "y": 0.5, "z": 0.0}},
      "editorData": {"type": "MAP", "mapVal": [{"key": "category", "value": {"type": "STRING", "strVal": "Transform"}}]},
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
      "editorData": {"type": "MAP", "mapVal": [{"key": "category", "value": {"type": "STRING", "strVal": "Filters"}}]},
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
  "title": "builtin.layer.shader instance",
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
      "const": "SHADER_LAYER"
    },
    "prototype": {
      "const": "builtin.layer.shader"
    },
    "name": {
      "type": "string",
      "default": "Shader"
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
              "description": "Whether this layer, and the child layers it samples, exist on the canvas"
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
              "description": "Where the layer sits (x, y) and its depth (z)"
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
              "description": "0 Relative, 1 Absolute: inside a layout parent, whether that parent places the layer or its own Position and Anchor do"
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
              "description": "Width and height of the rectangle the shader fills, which also sets iResolution"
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
              "description": "Origin point on the layer and on its parent, locked together"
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
              "const": "Opacity",
              "description": "Overall layer transparency (Core Animation renderer only)"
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
              "description": "Corner rounding; auto corners copy the first value (Core Animation renderer only)"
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
              "description": "Continuous (smoothed) curves on rounded corners (Core Animation renderer only)"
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
              "const": "_skslShaderSource",
              "description": "The SKSL shader code: `main(fragCoord)` returns each pixel's color. Hidden; edited in the shader editor"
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
              "const": 14001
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
              "const": "_metalShaderSource",
              "description": "Metal translation of the SKSL, written by the editor on each successful compile; what the Core Animation renderer runs. Hidden"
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
              "const": 14002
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
              "const": "_shaderUniforms",
              "description": "JSON list of the shader's uniforms, written by the editor; ties each Uniforms input to its uniform name. Hidden"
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
              "const": 14003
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
              "description": "Space kept around the layer when a layout parent places it (Relative only)"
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
              "description": "Stroke color; has no effect on this layer"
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
              "description": "Stroke width; has no effect on this layer"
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
              "description": "Stroke start; has no effect on this layer"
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
              "description": "Stroke end; has no effect on this layer"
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
              "description": "Stroke line cap, 0 Butt, 1 Round, 2 Square; has no effect on this layer"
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
              "description": "Stroke line join, 0 Miter, 1 Round, 2 Bevel; has no effect on this layer"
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
              "description": "Stroke position, 0 Inside, 1 Center, 2 Outside; has no effect on this layer"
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
              "description": "Shadow color; has no effect on this layer"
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
              "description": "Shadow opacity; has no effect on this layer"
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
              "description": "Shadow blur radius; has no effect on this layer"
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
              "description": "Shadow offset; has no effect on this layer"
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
              "description": "Transform scale per axis; auto Y and Z copy X"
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
              "description": "How the layer composites onto what is behind it (Core Animation renderer only): 0 Normal, 1 Darken, 2 Multiply, 3 Color Burn, 4 Lighten, 5 Screen, 6 Color Dodge, 7 Overlay, 8 Soft Light, 9 Hard Light, 10 Difference, 11 Exclusion, 12 Hue, 13 Saturation, 14 Color, 15 Luminosity, 16 Plus Lighter, 17 Plus Darker"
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
              "description": "Layer effects applied to the rendered layer (Core Animation renderer only)"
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
