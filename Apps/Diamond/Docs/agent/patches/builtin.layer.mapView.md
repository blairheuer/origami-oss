---
name: Map View
prototype: builtin.layer.mapView
category: Utility
layer: true
container: false
stateful: true
deviceFunction: false
component: false
variableType: false
keywords: [map, maps, mapkit, interactive map, location, latitude, longitude, coordinates, pins, markers, annotations, satellite, hybrid, user location, follow user, pan, zoom, region, geography, navigation]
aliases: []
shortcut: null
libraryTags: ["mediaLayer"]
availableInComponentsOnly: false
---

## Short Description

Drop a live, pannable map into your prototype. Add pins, show the user's location, and read back where the viewer has panned.

## Pseudocode

```
mapView(center, span, annotations, style, userLocationMode, ...) -> {loading, regionChanged, visibleCenter, visibleSpan, locatingUser, userLocationAvailable, userLocation}  // outputs are reported back by the live map, not computed from inputs
```

## Description

Map View is a layer that shows an interactive map, centered on a latitude/longitude with a span that sets the zoom. It supports pins from a JSON array, Standard, Hybrid or Satellite styles, and showing or following the device's location. Its outputs report what the running map is doing: whether it is loading, the region currently in view, a pulse when that region changes, and the user's location.

## Ports

### Inputs

| Name          | Type          | typeInfo                            | Default                      | Loop           | Category  | Description | Tag   |
|---------------|---------------|-------------------------------------|------------------------------|----------------|-----------|-------------|-------|
| Enable        | Boolean       | `BOOLEAN`                           | true                         | Loop the Patch |           | Shows the map; when false the map is removed and every output returns to false or (0, 0) | 1     |
| Position      | Point 3D      | `VEC3` subtype 1 (Point 3D)         | (0, 0, 0)                    | Loop the Patch |           | Where the map sits when Position Type is Absolute | 2     |
| Position Type | Position Type | `INTEGER` subtype 3 (Position Type) | 0                            | Loop the Patch |           | 0 Relative, 1 Absolute. Whether the containing layer's layout places the map, or its own Anchor and Position do | 30    |
| Size          | Size          | `DIMENSION_VEC2`                    | (300, 300)                   | Loop the Patch |           | Width and height of the map view | 3     |
| Anchor        | Anchor        | `VEC2` subtype 5 (Anchor)           | (0, 0)                       | Loop the Patch |           | Point on the map that is its origin, and the point in the containing layer it sits at | 14    |
| Opacity       | Progress      | `FLOAT` subtype 6 (Progress)        | 1                            | Loop the Patch |           | How opaque the whole map is, 0 transparent to 1 solid | 7     |
| Margin        | Edges         | `VEC4` subtype 12 (Edges)           | (0, 0, 0, 0)                 | Loop the Patch | Layout    | Layout margin: space kept around the map when the containing layer's layout arranges it | 405   |
| Scale         | Point 3D      | `VEC3` subtype 6 (Point 3D)         | (1, auto, auto)              | Loop the Patch | Transform | Transform scale on X, Y and Z; Y and Z on auto follow X | 13    |
| Rotation      | Rotation 3D   | `VEC3` subtype 3 (Rotation 3D)      | (0, 0, 0)                    | Loop the Patch | Transform | Transform rotation of the map view around X, Y and Z | 4     |
| Pivot         | Point 3D      | `VEC3` subtype 5 (Point 3D)         | (0.5, 0.5, 0)                | Loop the Patch | Transform | Transform origin for Rotation and Scale, independent of Anchor | 5     |
| Map Center    |               | `VEC2` subtype 14                   | (36.4585911, -92.913428)     | Loop the Patch | Map       | Latitude (X) and longitude (Y) the map centers on; applied when it changes | 12000 |
| Map Span      |               | `VEC2` subtype 15                   | (0.0647711474, 0.0868023957) | Loop the Patch | Map       | How many degrees of latitude (X) and longitude (Y) the map shows, i.e. zoom; applied when it changes | 12001 |
| Annotations   | JSON          | `UNSTRUCTURED`                      | `[]`                         | Loop the Patch | Map       | Array of pin objects, each with `id`, `latitude`, `longitude` and optional `title`, `subtitle`, `image` | 12004 |
| Map Style     | Enum          | `INTEGER` subtype 2 (Enum)          | 0                            | Loop the Patch | Map       | 0 Standard, 1 Hybrid, 2 Satellite | 12005 |
| Show POI      | Boolean       | `BOOLEAN`                           | true                         | Loop the Patch | Map       | Shows the map's built-in points of interest (businesses, landmarks) | 12002 |
| Show Scale    | Boolean       | `BOOLEAN`                           | false                        | Loop the Patch | Controls  | Shows the map's distance scale control | 12006 |
| Show Compass  | Boolean       | `BOOLEAN`                           | true                         | Loop the Patch | Controls  | Shows the map's compass control | 12007 |
| User Location | Enum          | `INTEGER` subtype 2 (Enum)          | 0                            | Loop the Patch | Map       | 0 Off, 1 Show, 2 Follow, 3 Follow with Heading. Whether the device's location is shown and whether the map tracks it | 12008 |
| Appearance    | Enum          | `INTEGER` subtype 2 (Enum)          | 0                            | Loop the Patch | Map       | 0 Default, 1 Light, 2 Dark. Light or dark map rendering; Default follows the system | 12003 |
| Blend Mode    | Enum          | `INTEGER` subtype 2 (Enum)          | 0                            | Loop the Patch | Filters   | 0 Normal, 1 Darken, 2 Multiply, 3 Color Burn, 4 Lighten, 5 Screen, 6 Color Dodge, 7 Overlay, 8 Soft Light, 9 Hard Light, 10 Difference, 11 Exclusion, 12 Hue, 13 Saturation, 14 Color, 15 Luminosity, 16 Plus Lighter, 17 Plus Darker. How the map composites over the layers behind it | 38    |
| Effects       | Layer Effects | `LAYER_EFFECTS`                     | Empty                        | Loop the Patch | Filters   | Layer effects applied to the map's content | 39    |

### Outputs

| Name                    | Type    | typeInfo                    | Default | Category | Description | Tag  |
|-------------------------|---------|-----------------------------|---------|----------|-------------|------|
| Loading                 | Boolean | `BOOLEAN`                   |         |          | True while the map is loading its map data | 2001 |
| Region Changed          | Pulse   | `BOOLEAN` subtype 1 (Pulse) |         |          | Pulses when the map reports that its visible region has moved, such as after a pan or zoom | 2002 |
| Visible Map Center      |         | `VEC2` subtype 14           |         |          | Latitude (X) and longitude (Y) at the center of what the map currently shows | 2003 |
| Visible Map Span        |         | `VEC2` subtype 15           |         |          | Degrees of latitude (X) and longitude (Y) the map currently shows | 2004 |
| Locating User           | Boolean | `BOOLEAN`                   |         |          | True from when the map starts locating the device until it stops, locating fails, or User Location is set to Off | 2005 |
| User Location Available | Boolean | `BOOLEAN`                   |         |          | True when the map has a valid fix on the device's location | 2006 |
| User Location           |         | `VEC2` subtype 14           |         |          | The device's latitude (X) and longitude (Y); (0, 0) when no fix is available | 2007 |

## Port Notes

**Coordinates**: Every coordinate pair on this patch puts latitude in X and longitude in Y. Map Center, Visible Map Center and User Location are positions in degrees; the editor labels their fields `lat` and `lon`. Map Span and Visible Map Span are extents in degrees; the editor labels them `Δlat` and `Δlon`. A Visible Map Center or User Location output can be wired directly into Map Center.

**Inputs versus outputs**: The inputs describe what the map should show. The outputs come from the map as it runs, not from the inputs. After a pan, Visible Map Center and Visible Map Span hold the new region while Map Center and Map Span keep their values.

**User Location group**: The three user outputs (Locating User, User Location Available, User Location) only become active when User Location is something other than Off. Setting it to Off clears all three to false and (0, 0).

**Annotations shape**: Annotations takes a JSON array. Each element is an object:

| Key | Required | Value |
|---|---|---|
| `id` | yes | non-empty text, unique among valid entries |
| `latitude` | yes | number (whole or decimal), finite |
| `longitude` | yes | number (whole or decimal), finite |
| `title` | no | text |
| `subtitle` | no | text |
| `image` | no | an Image value |

**Layer ports**: Enable through Pivot, Blend Mode and Effects work as they do on other layers. The Map and Controls ports are specific to this patch.

## How It Works

**The map is live.** Map View puts a real, interactive map (Apple MapKit) inside the layer. The patch doesn't compute its outputs. Whenever something changes, the running map reports its state back to the patch, and the patch passes that state to the outputs. Before the map has reported anything, for example on the first frames or while no viewer is running the prototype, every output is false or (0, 0). After that, the most recent report is kept until the map sends a new one.

**Map Center and Map Span apply only when they change.** The map jumps to Map Center and Map Span when it is first created and whenever either value changes. While the inputs stay the same, a viewer can pan and zoom freely and nothing snaps the map back. Setting an input to the value it already holds does nothing, even if the map has since been panned away. To bring the map back, send a different value, or use Visible Map Center as the starting point. Changing Map Style also keeps the region currently in view.

**Out-of-range coordinates are clamped by the map, not by the port.** Latitude is held to −90…90 and longitude to −180…180. A center that isn't a finite number becomes (0, 0). For Map Span, latitude is held to 0…180 and longitude to 0…360, and a span that isn't a finite number shows the whole world (180, 360). For example, a Map Center of (120, 200) shows (90, 180). Visible Map Center and Visible Map Span are read back from the map, so they show what is actually in view rather than repeating the inputs.

**Region Changed.** Whenever the map reports a visible region that differs from its last report (panning, zooming, or following the user's location), it counts up a change counter. When the patch sees that counter rise, Region Changed pulses for one evaluation. The patch then runs again on the next frame, and the pulse returns to false. If the region changes on back-to-back frames, each change still arrives as a separate pulse. The first report after the map appears, or after Enable goes from false back to true, sets a baseline and never pulses. When Map Center or Map Span moves the map, the new region is recorded without counting as a change.

**Enable.** When Enable is false, the map layer is removed. All outputs read false and (0, 0), and the region baseline is cleared, so turning the map back on doesn't produce a stale pulse.

**Annotations.** Each valid entry becomes a pin. Without `image`, the pin is the standard map marker. With `image`, the picture is the pin, requested at 64 × 64 points. On Mac, a larger image is scaled down so its longer side is 64 points. Tapping a pin that has a `title` or `subtitle` opens a callout showing that text. Entries are skipped, not reported, when:
- the element is not an object, or `id` is missing or empty;
- an earlier valid entry already used this `id` (the first valid one wins);
- `latitude` or `longitude` is missing, not a number, or not finite;
- `title` or `subtitle` is present but isn't text;
- `image` is present but isn't a valid Image (a video, for example).

If Annotations isn't an array at all, no pins appear. Pin coordinates are clamped like Map Center. When the array changes, pins whose `id` and content are unchanged are left alone, and a selected pin stays selected.

**User Location modes.** Off hides the location dot and clears the user outputs. Show displays the device's location without moving the map. Follow keeps the map centered on the user. Follow with Heading also rotates to the device's heading on iPhone and iPad. On Mac it behaves like Follow. Locating User turns true when the map starts locating the device and false when it stops locating. When a fix arrives, User Location Available turns true and User Location holds the coordinate. If locating fails, all three return to false and (0, 0).

**Loading** turns true when the map starts loading its map data. It turns false when loading finishes or fails.

**Map Style and Show POI.** Standard and Hybrid respect Show POI: off hides every point-of-interest category. On macOS 13 / iOS 16 and later, Satellite is built without a point-of-interest filter, so Show POI has no effect on it. On earlier systems, the filter is applied for every style.

**Appearance.** Light and Dark force the map's look. On iPhone and iPad, Default follows the system setting. On Mac, it follows the app's light or dark appearance.

**Interaction.** Panning, zooming, rotating and tilting work only while the prototype is playing. When the prototype is paused, or the renderer is producing a preview image, the map is frozen. In the Mac viewer, double-clicking zooms in 2× centered on the click. A trackpad pinch zooms around the pointer. Clicking a pin selects it, and a single click elsewhere deselects.

**Loops.** Each loop index creates its own map. Every input is read per index, and each map reports its own outputs, so the outputs loop with the patch.

## Examples

- **Store locator** - Feed a JSON array of store pins into Annotations, each with a title and address subtitle, and let viewers tap a pin to see its callout
- **"Search this area" button** - Show a button when Region Changed pulses, then send Visible Map Center and Visible Map Span to a search request
- **Recenter on me** - Set User Location to Show and, on a button tap, send User Location into Map Center to jump back to the user
- **Turn-by-turn feel** - Set User Location to Follow with Heading so the map tracks and rotates with the device while walking
- **Satellite toggle** - Drive Map Style from a switch to flip between Standard and Satellite without losing the current view
- **Dark mode map** - Set Appearance to Dark so the map matches a dark-themed screen regardless of system setting
- **Loading shimmer** - Show a placeholder over the map while Loading is true

## Notes

- Map Center and Map Span declare latitude/longitude bounds, but the patch doesn't clamp them. The map clamps the values when it applies them.
- Map View can't hold child layers.
- When several viewers run the same prototype, the primary viewer's map reports are the ones the outputs use.
- To show a map without these live outputs, use the separate Map patch.
- Location also gives the device's position, without showing a map.

## JavaScript

```javascript
// The patch does not compute outputs: the live map reports them, keyed per loop index.
// state = { lastSequence: undefined } kept per loop index across evaluations.
function evaluateMapView(enable, report /* from the running map, or null */, state, prevPulse) {
  let out = { loading: false, regionChanged: false, visibleCenter: [0, 0], visibleSpan: [0, 0],
              locatingUser: false, userLocationAvailable: false, userLocation: [0, 0] };
  if (enable && report) {
    out = { ...report, regionChanged: false };
    // First report after appearing only sets a baseline; later increases pulse.
    out.regionChanged = state.lastSequence !== undefined && report.regionChangeSequence > state.lastSequence;
    state.lastSequence = report.regionChangeSequence;
  } else {
    state.lastSequence = undefined; // disabled or no report: reset baseline
  }
  // A pulse is followed by another evaluation next frame, which returns it to false.
  return out;
}

// What the map does with the inputs (renderer side)
const clamp = (v, lo, hi) => Math.min(hi, Math.max(lo, v));
function applyRegion(center, span) {
  const c = [center[0], center[1]].every(Number.isFinite)
    ? [clamp(center[0], -90, 90), clamp(center[1], -180, 180)] : [0, 0];
  const s = [span[0], span[1]].every(Number.isFinite)
    ? [clamp(span[0], 0, 180), clamp(span[1], 0, 360)] : [180, 360];
  return { center: c, span: s };
}
```

## Swift

```swift
import MapKit
import SwiftUI

// Map View ≈ SwiftUI Map with a camera binding and annotations; outputs ≈ what MapKit reports back.
struct Pin: Identifiable { let id: String; let coordinate: CLLocationCoordinate2D; let title: String? }

struct MapViewLayer: View {
    @State var position: MapCameraPosition = .region(MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 36.4585911, longitude: -92.913428),   // Map Center (lat, lon)
        span: MKCoordinateSpan(latitudeDelta: 0.0647711474, longitudeDelta: 0.0868023957))) // Map Span
    let pins: [Pin]                                   // Annotations
    var onRegionChanged: (MKCoordinateRegion) -> Void // Region Changed + Visible Map Center/Span

    var body: some View {
        Map(position: $position) {
            ForEach(pins) { pin in Marker(pin.title ?? "", coordinate: pin.coordinate) }
            UserAnnotation()                          // User Location: Show
        }
        .mapStyle(.standard(pointsOfInterest: .all))  // Map Style / Show POI (.hybrid, .imagery)
        .mapControls { MapCompass(); MapScaleView() } // Show Compass / Show Scale
        .onMapCameraChange(frequency: .onEnd) { ctx in onRegionChanged(ctx.region) }
        .frame(width: 300, height: 300)               // Size
        .preferredColorScheme(nil)                    // Appearance: Default / .light / .dark
    }
}
```

## Sample

```json
{
  "identifier": 1279676797443633811,
  "builtin": "MAP_VIEW_LAYER",
  "prototype": "builtin.layer.mapView",
  "layerHierarchy": {"identifier": 0},
  "name": "Map View",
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
      "defaultValue": {"type": "DIMENSION_VEC2", "dimensionVec2Val": {
        "x": {"type": "FIXED", "value": 300.0},
        "y": {"type": "FIXED", "value": 300.0}
      }},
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
      "identifier": 0, "tag": 7, "name": "Opacity",
      "typeInfo": {
        "type": "FLOAT", "subtype": 6,
        "minimumValue": {"type": "FLOAT", "floatVal": 0.0},
        "maximumValue": {"type": "FLOAT", "floatVal": 1.0}
      },
      "defaultValue": {"type": "FLOAT", "floatVal": 1.0},
      "editorData": {"type": "MAP", "mapVal": []},
      "loopBehavior": "Default", "virtualPortID": 0
    },
    {
      "identifier": 0, "tag": 405, "name": "Margin",
      "typeInfo": {"type": "VEC4", "subtype": 12},
      "defaultValue": {"type": "VEC4", "float4Val": {"x": 0.0, "y": 0.0, "z": 0.0, "w": 0.0}},
      "editorData": {"type": "MAP", "mapVal": [
        {"key": "category", "value": {"type": "STRING", "strVal": "Layout"}}
      ]},
      "loopBehavior": "Default", "virtualPortID": 0
    },
    {
      "identifier": 0, "tag": 13, "name": "Scale",
      "typeInfo": {
        "type": "VEC3", "subtype": 6,
        "autoSentinelValue": {"type": "INTEGER", "intVal": -10000},
        "dependencyVector": [0, 0, 0]
      },
      "defaultValue": {"type": "VEC3", "float3Val": {"x": 1.0, "y": -10000.0, "z": -10000.0}},
      "editorData": {"type": "MAP", "mapVal": [
        {"key": "category", "value": {"type": "STRING", "strVal": "Transform"}}
      ]},
      "loopBehavior": "Default", "virtualPortID": 0
    },
    {
      "identifier": 0, "tag": 4, "name": "Rotation",
      "typeInfo": {"type": "VEC3", "subtype": 3},
      "defaultValue": {"type": "VEC3", "float3Val": {"x": 0.0, "y": 0.0, "z": 0.0}},
      "editorData": {"type": "MAP", "mapVal": [
        {"key": "category", "value": {"type": "STRING", "strVal": "Transform"}}
      ]},
      "loopBehavior": "Default", "virtualPortID": 0
    },
    {
      "identifier": 0, "tag": 5, "name": "Pivot",
      "typeInfo": {"type": "VEC3", "subtype": 5},
      "defaultValue": {"type": "VEC3", "float3Val": {"x": 0.5, "y": 0.5, "z": 0.0}},
      "editorData": {"type": "MAP", "mapVal": [
        {"key": "category", "value": {"type": "STRING", "strVal": "Transform"}}
      ]},
      "loopBehavior": "Default", "virtualPortID": 0
    },
    {
      "identifier": 0, "tag": 12000, "name": "Map Center",
      "typeInfo": {
        "type": "VEC2", "subtype": 14,
        "minimumValue": {"type": "VEC2", "float2Val": {"x": -90.0, "y": -180.0}},
        "maximumValue": {"type": "VEC2", "float2Val": {"x": 90.0, "y": 180.0}}
      },
      "defaultValue": {"type": "VEC2", "float2Val": {"x": 36.4585911, "y": -92.913428}},
      "editorData": {"type": "MAP", "mapVal": [
        {"key": "category", "value": {"type": "STRING", "strVal": "Map"}}
      ]},
      "loopBehavior": "Default", "virtualPortID": 0
    },
    {
      "identifier": 0, "tag": 12001, "name": "Map Span",
      "typeInfo": {
        "type": "VEC2", "subtype": 15,
        "minimumValue": {"type": "VEC2", "float2Val": {"x": 0.0, "y": 0.0}}
      },
      "defaultValue": {"type": "VEC2", "float2Val": {"x": 0.0647711474, "y": 0.0868023957}},
      "editorData": {"type": "MAP", "mapVal": [
        {"key": "category", "value": {"type": "STRING", "strVal": "Map"}}
      ]},
      "loopBehavior": "Default", "virtualPortID": 0
    },
    {
      "identifier": 0, "tag": 12004, "name": "Annotations",
      "typeInfo": {"type": "UNSTRUCTURED", "subtype": 0},
      "defaultValue": {"type": "UNSTRUCTURED", "unstructuredVal": {"type": "ARRAY", "arrayVal": {"value": []}}},
      "editorData": {"type": "MAP", "mapVal": [
        {"key": "category", "value": {"type": "STRING", "strVal": "Map"}}
      ]},
      "loopBehavior": "Default", "virtualPortID": 0
    },
    {
      "identifier": 0, "tag": 12005, "name": "Map Style",
      "typeInfo": {"type": "INTEGER", "subtype": 2},
      "defaultValue": {"type": "INTEGER", "intVal": 0},
      "editorData": {"type": "MAP", "mapVal": [
        {"key": "category", "value": {"type": "STRING", "strVal": "Map"}},
        {"key": "enumOptions", "value": {"type": "ARRAY", "arrayVal": {"value": [
          {"type": "STRING", "strVal": "Standard"},
          {"type": "STRING", "strVal": "Hybrid"},
          {"type": "STRING", "strVal": "Satellite"}
        ]}}}
      ]},
      "loopBehavior": "Default", "virtualPortID": 0
    },
    {
      "identifier": 0, "tag": 12002, "name": "Show POI",
      "typeInfo": {"type": "BOOLEAN", "subtype": 0},
      "defaultValue": {"type": "BOOLEAN", "boolVal": true},
      "editorData": {"type": "MAP", "mapVal": [
        {"key": "category", "value": {"type": "STRING", "strVal": "Map"}}
      ]},
      "loopBehavior": "Default", "virtualPortID": 0
    },
    {
      "identifier": 0, "tag": 12006, "name": "Show Scale",
      "typeInfo": {"type": "BOOLEAN", "subtype": 0},
      "defaultValue": {"type": "BOOLEAN", "boolVal": false},
      "editorData": {"type": "MAP", "mapVal": [
        {"key": "category", "value": {"type": "STRING", "strVal": "Controls"}}
      ]},
      "loopBehavior": "Default", "virtualPortID": 0
    },
    {
      "identifier": 0, "tag": 12007, "name": "Show Compass",
      "typeInfo": {"type": "BOOLEAN", "subtype": 0},
      "defaultValue": {"type": "BOOLEAN", "boolVal": true},
      "editorData": {"type": "MAP", "mapVal": [
        {"key": "category", "value": {"type": "STRING", "strVal": "Controls"}}
      ]},
      "loopBehavior": "Default", "virtualPortID": 0
    },
    {
      "identifier": 0, "tag": 12008, "name": "User Location",
      "typeInfo": {"type": "INTEGER", "subtype": 2},
      "defaultValue": {"type": "INTEGER", "intVal": 0},
      "editorData": {"type": "MAP", "mapVal": [
        {"key": "category", "value": {"type": "STRING", "strVal": "Map"}},
        {"key": "enumOptions", "value": {"type": "ARRAY", "arrayVal": {"value": [
          {"type": "STRING", "strVal": "Off"},
          {"type": "STRING", "strVal": "Show"},
          {"type": "STRING", "strVal": "Follow"},
          {"type": "STRING", "strVal": "Follow with Heading"}
        ]}}}
      ]},
      "loopBehavior": "Default", "virtualPortID": 0
    },
    {
      "identifier": 0, "tag": 12003, "name": "Appearance",
      "typeInfo": {"type": "INTEGER", "subtype": 2},
      "defaultValue": {"type": "INTEGER", "intVal": 0},
      "editorData": {"type": "MAP", "mapVal": [
        {"key": "category", "value": {"type": "STRING", "strVal": "Map"}},
        {"key": "enumOptions", "value": {"type": "ARRAY", "arrayVal": {"value": [
          {"type": "STRING", "strVal": "Default"},
          {"type": "STRING", "strVal": "Light"},
          {"type": "STRING", "strVal": "Dark"}
        ]}}}
      ]},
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
      "editorData": {"type": "MAP", "mapVal": [
        {"key": "category", "value": {"type": "STRING", "strVal": "Filters"}}
      ]},
      "loopBehavior": "Default", "virtualPortID": 0
    }
  ],
  "outputs": [
    {
      "identifier": 0, "tag": 2001, "name": "Loading",
      "typeInfo": {"type": "BOOLEAN", "subtype": 0},
      "defaultValue": {"type": "BOOLEAN", "boolVal": false},
      "editorData": {"type": "MAP", "mapVal": []},
      "loopBehavior": "Default", "virtualPortID": 0
    },
    {
      "identifier": 0, "tag": 2002, "name": "Region Changed",
      "typeInfo": {"type": "BOOLEAN", "subtype": 1},
      "defaultValue": {"type": "BOOLEAN", "boolVal": false},
      "editorData": {"type": "MAP", "mapVal": []},
      "loopBehavior": "Default", "virtualPortID": 0
    },
    {
      "identifier": 0, "tag": 2003, "name": "Visible Map Center",
      "typeInfo": {"type": "VEC2", "subtype": 14},
      "defaultValue": {"type": "VEC2", "float2Val": {"x": 0.0, "y": 0.0}},
      "editorData": {"type": "MAP", "mapVal": []},
      "loopBehavior": "Default", "virtualPortID": 0
    },
    {
      "identifier": 0, "tag": 2004, "name": "Visible Map Span",
      "typeInfo": {"type": "VEC2", "subtype": 15},
      "defaultValue": {"type": "VEC2", "float2Val": {"x": 0.0, "y": 0.0}},
      "editorData": {"type": "MAP", "mapVal": []},
      "loopBehavior": "Default", "virtualPortID": 0
    },
    {
      "identifier": 0, "tag": 2005, "name": "Locating User",
      "typeInfo": {"type": "BOOLEAN", "subtype": 0},
      "defaultValue": {"type": "BOOLEAN", "boolVal": false},
      "editorData": {"type": "MAP", "mapVal": []},
      "loopBehavior": "Default", "virtualPortID": 0
    },
    {
      "identifier": 0, "tag": 2006, "name": "User Location Available",
      "typeInfo": {"type": "BOOLEAN", "subtype": 0},
      "defaultValue": {"type": "BOOLEAN", "boolVal": false},
      "editorData": {"type": "MAP", "mapVal": []},
      "loopBehavior": "Default", "virtualPortID": 0
    },
    {
      "identifier": 0, "tag": 2007, "name": "User Location",
      "typeInfo": {"type": "VEC2", "subtype": 14},
      "defaultValue": {"type": "VEC2", "float2Val": {"x": 0.0, "y": 0.0}},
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
            {"key": "category", "value": {"type": "STRING", "strVal": "Utility"}},
            {"key": "tags", "value": {"type": "ARRAY", "arrayVal": {"value": [
              {"type": "STRING", "strVal": "mediaLayer"}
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
  "title": "builtin.layer.mapView instance",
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
      "const": "MAP_VIEW_LAYER"
    },
    "prototype": {
      "const": "builtin.layer.mapView"
    },
    "name": {
      "type": "string",
      "default": "Map View"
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
                    "strVal": "Utility"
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
              "description": "Shows the map; when false the map is removed and every output returns to false or (0, 0)"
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
              "description": "Where the map sits when Position Type is Absolute"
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
              "description": "0 Relative, 1 Absolute. Whether the containing layer's layout places the map, or its own Anchor and Position do"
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
              "description": "Width and height of the map view"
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
              "description": "Point on the map that is its origin, and the point in the containing layer it sits at"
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
              "description": "How opaque the whole map is, 0 transparent to 1 solid"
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
              "const": "Margin",
              "description": "Layout margin: space kept around the map when the containing layer's layout arranges it"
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
              "const": "Scale",
              "description": "Transform scale on X, Y and Z; Y and Z on auto follow X"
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
              "description": "Transform rotation of the map view around X, Y and Z"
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
              "description": "Transform origin for Rotation and Scale, independent of Anchor"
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
              "const": "Map Center",
              "description": "Latitude (X) and longitude (Y) the map centers on; applied when it changes"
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
                  "const": 14
                }
              }
            },
            "tag": {
              "const": 12000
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
              "const": "Map Span",
              "description": "How many degrees of latitude (X) and longitude (Y) the map shows, i.e. zoom; applied when it changes"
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
                  "const": 15
                }
              }
            },
            "tag": {
              "const": 12001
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
              "const": "Annotations",
              "description": "Array of pin objects, each with `id`, `latitude`, `longitude` and optional `title`, `subtitle`, `image`"
            },
            "typeInfo": {
              "type": "object",
              "required": [
                "type"
              ],
              "properties": {
                "type": {
                  "const": "UNSTRUCTURED"
                },
                "subtype": {
                  "const": 0
                }
              }
            },
            "tag": {
              "const": 12004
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
              "const": "Map Style",
              "description": "0 Standard, 1 Hybrid, 2 Satellite"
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
              "const": 12005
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
              "const": "Show POI",
              "description": "Shows the map's built-in points of interest (businesses, landmarks)"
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
              "const": 12002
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
              "const": "Show Scale",
              "description": "Shows the map's distance scale control"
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
              "const": 12006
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
              "const": "Show Compass",
              "description": "Shows the map's compass control"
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
              "const": 12007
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
              "const": "User Location",
              "description": "0 Off, 1 Show, 2 Follow, 3 Follow with Heading. Whether the device's location is shown and whether the map tracks it"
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
              "const": 12008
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
              "const": "Appearance",
              "description": "0 Default, 1 Light, 2 Dark. Light or dark map rendering; Default follows the system"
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
              "const": 12003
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
              "description": "0 Normal, 1 Darken, 2 Multiply, 3 Color Burn, 4 Lighten, 5 Screen, 6 Color Dodge, 7 Overlay, 8 Soft Light, 9 Hard Light, 10 Difference, 11 Exclusion, 12 Hue, 13 Saturation, 14 Color, 15 Luminosity, 16 Plus Lighter, 17 Plus Darker. How the map composites over the layers behind it"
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
              "description": "Layer effects applied to the map's content"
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
      "minItems": 21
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
              "const": "Loading",
              "description": "True while the map is loading its map data"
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
              "const": "Region Changed",
              "description": "Pulses when the map reports that its visible region has moved, such as after a pan or zoom"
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
              "const": 2002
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
              "const": "Visible Map Center",
              "description": "Latitude (X) and longitude (Y) at the center of what the map currently shows"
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
                  "const": 14
                }
              }
            },
            "tag": {
              "const": 2003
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
              "const": "Visible Map Span",
              "description": "Degrees of latitude (X) and longitude (Y) the map currently shows"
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
                  "const": 15
                }
              }
            },
            "tag": {
              "const": 2004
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
              "const": "Locating User",
              "description": "True from when the map starts locating the device until it stops, locating fails, or User Location is set to Off"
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
              "const": 2005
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
              "const": "User Location Available",
              "description": "True when the map has a valid fix on the device's location"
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
              "const": 2006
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
              "const": "User Location",
              "description": "The device's latitude (X) and longitude (Y); (0, 0) when no fix is available"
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
                  "const": 14
                }
              }
            },
            "tag": {
              "const": 2007
            }
          }
        }
      ],
      "minItems": 7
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
