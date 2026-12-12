---
title: Types
description: Every port has a type, and any value can feed any port. The port that reads a value converts it, by fixed rules, so values flow freely through every prototype.
---

Every value in Origami has a type (a number, a color, a position, some text), and every port expects one. Any output can still connect to any input: the port that reads a value converts it to its own type, by fixed rules, every time. This is type fluidity, and Origami relies on it everywhere.

> **Note:** A type mismatch is never an error in Origami. No port refuses a value; it converts it.

## Values convert where they're read

**A wire carries a value unchanged. Each port that reads it converts it to its own type.**

- One output can feed ports of different types, and each converts the value its own way.
- Most graphs depend on this without anyone noticing: a Switch's Boolean drives an Option Picker, an animation's Number moves a Position, a counter's Index shows up in a Text layer.

## Conversion is a building tool

**Wiring across types is often the simplest way to build something.**

| To | Wire |
|---|---|
| choose between two options | a Boolean into an Index (false 0, true 1) |
| set both axes from one number | a Number into a Position or Size |
| use one axis | a Position into a Number (gives X), or Point Unpack for the others |
| show any value | it into a Text layer |
| fire on a condition | a Boolean into a Pulse input: it fires when the Boolean turns on, once |
| convert on purpose | the value through a Splitter set to the target type |

## The rules

**Conversions never vary: the same value always converts the same way. These are the ones that surprise people.**

| From → to | Result |
|---|---|
| Text → Boolean | true unless empty: `"false"` and `"0"` are true. To test text, use Equals |
| Text → Number | the leading number (`"42"` → 42, `"50%"` → 0.5); empty → 0; other text → 1 |
| Number → Index | cut toward zero: 2.7 → 2, −2.7 → −2; near-whole numbers snap (2.9999999 → 3) |
| Number → Position, Size, Point | every axis: 5 → (5, 5) |
| Number → Color | every channel, alpha included: 0.5 → (0.5, 0.5, 0.5, 0.5); 1.5 → 1 |
| Position or Point → Number | X: (3, 4) → 3 |
| Position → Point 3D | Z = 0 |
| Color → Number | 1 when there's a color, not its brightness |
| Color → Point 4D | R, G, B, A → X, Y, Z, W |
| Boolean → Text | `"1"` or `"0"` |
| Number → Text | up to 5 decimals: 3.14159265 → `"3.14159"` |
| Text → Size, over a wire | a number or a percentage; words such as `"Grow"` become 1. Choose Auto or Grow on the port itself |

Also: ports with a minimum and maximum clamp what they read, and media and Layer values pass through unconverted (a port that can't use one gets its default).

## The types

**`describe` with `types: true` lists every type and how it's written. The common ones:**

| Type | Holds | Written as |
|---|---|---|
| Number | a decimal (Progress, Duration and Rotation are Numbers) | `9` |
| Index | a whole number, counting from 0 | `3` |
| Boolean | true or false | `true` |
| Pulse | a Boolean that fires when it turns on | wired only |
| Text | a string | `"Hello"` |
| Color | red, green, blue, alpha, each 0–1 | `{R, G, B, A}` |
| Position, Anchor | two axes | `{X, Y}` |
| Size | width and height: points, `"50%"`, `"Auto"` or `"Grow"` | `{W, H}` |
| Point 3D, Point 4D | three or four axes | `{X, Y, Z}`, `{X, Y, Z, W}` |
| JSON | objects and arrays | JSON |
| Image, Video, Sound, 3D Model | media | a resource |

## Patches that switch type

**Many patches can change type, and their ports follow.**

- Add, Splitter, Option Picker, Loop Builder and others list their types as `variableTypes`. Change it from the patch's header, or with `setType` through the MCP.
- Some port names change with the type: Loop Builder's output is Numbers, Colors or Texts.

## In JavaScript

**JavaScript patches name the same types differently. Values still convert at the patch's ports.**

| In Origami | In the script | Value |
|---|---|---|
| Number | `types.NUMBER` | `0.5` |
| Index | `types.INTEGER` | `3` |
| Boolean, Pulse | `types.BOOLEAN`, `types.PULSE` | `true` |
| Text | `types.STRING` | `"Hello"` |
| Color | `types.COLOR` | `{x, y, z, w}`; outputs also take `{r, g, b, a}` |
| Position, Size | `types.POSITION`, `types.SIZE` | `{x, y}` |
| Point 3D | `types.POINT3D` | `{x, y, z}` |
| JSON | `types.JSON` | an object or array |

See the JavaScript Patch API.

## In the code

| For | See |
|---|---|
| Every conversion | `xplat/diamond/foundation/foundation/value.cpp` (`Value::asType()`) |
| Number → Index; Text → Number | `xplat/diamond/foundation/foundation/dconversion.cpp`, `types.h` (`stringToFloat`) |
| Conversion at ports and Splitters | `xplat/diamond/Engine/Engine/evaluation/EvalPort.cpp` |
| Range clamping | `xplat/diamond/foundation/foundation/type_info.cpp` (`castValueToType`) |
| JavaScript types | `xplat/diamond/jscore/jscore/jsi_origami_defines.cpp` |

## Investigate with the MCP

| To | Call |
|---|---|
| see a patch's port types and the types it can switch to | `describe` with `prototypes` |
| see what a value becomes | wire it into a Splitter of the target type; read the Splitter with `runtime_values` |
