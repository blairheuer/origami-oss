---
name: Video File
prototype: builtin.layer.video
category: Media
layer: true
container: false
stateful: true
deviceFunction: false
component: false
variableType: false
keywords: [video, movie, clip, player, playback, media layer, scrub, playback rate, loop video, mute, volume, mp4, mov, background video, audio metering]
aliases: []
shortcut: null
libraryTags: ["mediaLayer"]
availableInComponentsOnly: false
---

## Short Description

Play a video file as a layer, with play, speed, loop, scrub and volume controls.

## Pseudocode

```
videoFile(video, play, rate, loop, scrub, scrubTime, playback) -> {currentTime, duration, naturalSize, metering}  // currentTime from the frame clock × rate (Synchronous) or the player (Asynchronous); scrub wins
```

## Description

Video File is a layer that plays a video, sized and positioned like any other layer, with stroke, shadow, transform and filter controls. Play, Rate, Loop, Scrub, Scrub Time and Volume control playback. Current Time, Duration and Natural Size report the playback position and the video's length and size. Playback chooses whether time comes from the prototype's clock (Synchronous) or the video player's own clock (Asynchronous).

## Ports

### Inputs

| Name          | Type               | typeInfo                               | Default               | Loop           | Category  | Description | Tag |
|---------------|--------------------|----------------------------------------|-----------------------|----------------|-----------|-------------|-----|
| Enable        | Boolean            | `BOOLEAN`                              | true                  | Loop the Patch |           | Shows the layer and runs its playback; off hides it, resets its playback clock and zeroes Current Time, Duration and Natural Size | 1   |
| Position      | Point 3D           | `VEC3` subtype 1 (Point 3D)            | (0, 0, 0)             | Loop the Patch |           | Where the layer sits (x, y, z), measured from the point Anchor picks | 2   |
| Position Type | Position Type      | `INTEGER` subtype 3 (Position Type)    | 0                     | Loop the Patch |           | Whether the parent's layout places the layer or its own Position does: `0 Relative, 1 Absolute` | 30  |
| Size          | Size               | `DIMENSION_VEC2`                       | (300, 300)            | Loop the Patch |           | Width and height of the layer; an auto axis follows the video's natural size | 3   |
| Anchor        | Anchor             | `VEC2` subtype 5 (Anchor)              | (0, 0)                | Loop the Patch |           | The point on the layer, and on its parent, that Position is measured from | 14  |
| Video         | Video              | `VIDEO`                                | Empty                 | Loop the Patch |           | The video file to play | 23  |
| Fill Style    | Enum               | `INTEGER` subtype 2 (Enum)             | 0                     | Loop the Patch |           | How the video fits the layer's bounds: `0 Fill, 1 Fit, 2 Stretch` | 26  |
| Play          | Boolean            | `BOOLEAN`                              | true                  | Loop the Patch |           | Plays while on, pauses at the current time while off | 141 |
| Opacity       | Progress           | `FLOAT` subtype 6 (Progress)           | 1                     | Loop the Patch |           | Layer opacity, clamped to 0–1 | 7   |
| Radius        | Corner Radius      | `VEC4` subtype 13 (Corner Radius)      | (0, auto, auto, auto) | Loop the Patch |           | Corner radius per corner (top-left, top-right, bottom-left, bottom-right); auto corners copy another corner | 24  |
| Smoothing     | Boolean            | `BOOLEAN`                              | false                 | Loop the Patch |           | Uses smooth (continuous) corner curves for Radius | 40  |
| Rate          | Progress           | `FLOAT` subtype 6 (Progress)           | 1                     | Loop the Patch | Playback  | Playback speed multiplier: 1 is normal, 0 stops, negative plays backwards | 144 |
| Loop          | Boolean            | `BOOLEAN`                              | 1                     | Loop the Patch | Playback  | Starts over from the other end on reaching the end, instead of stopping | 145 |
| Scrub         | Boolean            | `BOOLEAN`                              | false                 | Loop the Patch | Playback  | While on, stops playback and shows the frame at Scrub Time | 142 |
| Scrub Time    | Duration           | `FLOAT` subtype 7 (Duration)           | 0                     | Loop the Patch | Playback  | The time in seconds to show while Scrub is on | 143 |
| Volume        | Progress           | `FLOAT` subtype 6 (Progress)           | 1                     | Loop the Patch | Playback  | Audio volume of the video's sound track, clamped to 0–1 | 146 |
| Playback      | Enum               | `INTEGER` subtype 2 (Enum)             | 1                     | Loop the Patch | Playback  | Which clock sets the playback time: `0 Synchronous` (the prototype's clock, with the player kept in sync), `1 Asynchronous` (the video player's own clock) | 147 |
| Margin        | Edges              | `VEC4` subtype 12 (Edges)              | (0, 0, 0, 0)          | Loop the Patch | Layout    | Space kept around the layer when a parent layout arranges it | 405 |
| Color         | Color              | `COLOR`                                | rgba(0, 0, 0, 1)      | Loop the Patch | Stroke    | Stroke color | 18  |
| Width         | Number             | `FLOAT` subtype 2 (Number)             | 0                     | Loop the Patch | Stroke    | Stroke width; 0 draws no stroke | 20  |
| Start         | Progress           | `FLOAT` subtype 6 (Progress)           | 0                     | Loop the Patch | Stroke    | Stroke start, as a fraction of the outline | 21  |
| End           | Progress           | `FLOAT` subtype 6 (Progress)           | 1                     | Loop the Patch | Stroke    | Stroke end, as a fraction of the outline | 22  |
| Line Cap      | Enum               | `INTEGER` subtype 2 (Enum)             | 0                     | Loop the Patch | Stroke    | Stroke end style: `0 Butt, 1 Round, 2 Square` | 27  |
| Line Join     | Enum               | `INTEGER` subtype 2 (Enum)             | 0                     | Loop the Patch | Stroke    | Stroke corner style: `0 Miter, 1 Round, 2 Bevel` | 34  |
| Position      | Enum               | `INTEGER` subtype 2 (Enum)             | 1                     | Loop the Patch | Stroke    | Stroke placement relative to the layer edge: `0 Inside, 1 Center, 2 Outside` | 29  |
| Color         | Color (solid only) | `COLOR` subtype 1 (Color (solid only)) | rgba(0, 0, 0, 1)      | Loop the Patch | Shadow    | Shadow color | 160 |
| Opacity       | Progress           | `FLOAT` subtype 6 (Progress)           | 0                     | Loop the Patch | Shadow    | Shadow opacity, clamped to 0–1; at 0 no shadow shows | 161 |
| Radius        | Number             | `FLOAT`                                | 1                     | Loop the Patch | Shadow    | Shadow blur radius; values below 0 become 0 | 163 |
| Offset        | Position           | `VEC2` subtype 1 (Position)            | (0, 0)                | Loop the Patch | Shadow    | Shadow offset (x, y) from the layer | 162 |
| Scale         | Point 3D           | `VEC3` subtype 6 (Point 3D)            | (1, auto, auto)       | Loop the Patch | Transform | Transform scale (x, y, z); auto Y and Z copy X | 13  |
| Rotation      | Rotation 3D        | `VEC3` subtype 3 (Rotation 3D)         | (0, 0, 0)             | Loop the Patch | Transform | Transform rotation around the x, y and z axes | 4   |
| Pivot         | Point 3D           | `VEC3` subtype 5 (Point 3D)            | (0.5, 0.5, 0)         | Loop the Patch | Transform | Transform origin for Rotation and Scale; (0.5, 0.5) is the center | 5   |
| Blend Mode    | Enum               | `INTEGER` subtype 2 (Enum)             | 0                     | Loop the Patch | Filters   | How the layer blends with what is behind it: `0 Normal, 1 Darken, 2 Multiply, 3 Color Burn, 4 Lighten, 5 Screen, 6 Color Dodge, 7 Overlay, 8 Soft Light, 9 Hard Light, 10 Difference, 11 Exclusion, 12 Hue, 13 Saturation, 14 Color, 15 Luminosity, 16 Plus Lighter, 17 Plus Darker` | 38  |
| Effects       | Layer Effects      | `LAYER_EFFECTS`                        | Empty                 | Loop the Patch | Filters   | Layer effects applied to the layer's contents | 39  |

### Outputs

| Name         | Type       | typeInfo                                  | Default | Category | Description | Tag  |
|--------------|------------|-------------------------------------------|---------|----------|-------------|------|
| Current Time | Duration   | `FLOAT` subtype 7 (Duration)              |         |          | Playback position in seconds; 0 while disabled | 1001 |
| Duration     | Duration   | `FLOAT` subtype 7 (Duration)              |         |          | Length of the loaded video in seconds; 0 until it loads or while disabled | 1002 |
| Natural Size |            | `VEC2` subtype 2                          |         |          | The video's own width and height as the player reports them; (0, 0) until it loads or while disabled | 1004 |
| Metering     | Connection | `PATCH_INDEX_PATH` subtype 1 (Connection) |         |          | A reference to this layer's audio, for an Audio Metering patch to read levels from | 1005 |

## Port Notes

**Every input loops the layer.** A loop on any input makes one video layer per loop index, each with its own player and its own playback state. A shorter loop wraps rather than clamps. Each output carries one value per loop index.

**Play, Rate, Loop, Scrub, Scrub Time and Playback work together.** Scrub overrides everything else: while it is on, playback stops and the frame at Scrub Time shows, whatever Play and Rate say. With Scrub off, the video plays only when Play is on and Rate is not 0. The sign of Rate decides the direction, so Loop wraps at the end going forwards and at the start going backwards.

**Playback decides where Current Time comes from.** Synchronous: the patch counts time itself from the prototype's frame clock multiplied by Rate, and the player is steered to match. Asynchronous (the default): the player keeps its own time, and Current Time reports what the player says. In both modes, while Scrub is on, Current Time is Scrub Time limited to between 0 and Duration.

**Outputs feed the layer back.** The patch passes its Current Time, Duration and Natural Size outputs back to the renderer. Current Time is the target the player follows in Synchronous mode. Natural Size drives auto-sizing.

**Layout ports in the editor.** Position Type and Margin only show when the layer's parent has a layout. Anchor is hidden for a Relative child of a layout, and Position can't be edited there. A port that is bound always shows, and a component's root layer shows every port.

**Position Type outside a layout.** When the parent has no layout, the layer is always positioned by Position and Anchor, whatever Position Type says.

## How It Works

**Starting and advancing (Synchronous).** On the first frame Play turns on, the clock starts without moving. Each later frame adds (time since last frame × Rate). At Rate 2, one second of prototype time moves Current Time two seconds. Turning Play off holds Current Time where it is. Turning it back on continues from there.

**Reaching the end (Synchronous).** Going forwards with Loop on, Current Time jumps back to exactly 0 when it reaches Duration; any overshoot is dropped. With Loop off it holds at Duration. Going backwards (Rate below 0), reaching 0 jumps to Duration with Loop on, or holds at 0 with it off. The end check going forwards only runs once Duration is known. So with no video loaded, or while it is still loading, a Synchronous clock keeps counting up past any length.

**Changing the video.** With Scrub off: in Synchronous mode, connecting a different video restarts Current Time at 0; in Asynchronous mode, Current Time comes from the player, so it reflects the new video's player position instead.

**Asynchronous timing.** Current Time, Duration and Natural Size come from the video player through the renderer's latest report. All three read 0 until the video is ready to play. The player's Current Time is kept between 0 and the video's length. With Play off, Rate 0 or Scrub on, the player stops. While Scrub is on, it seeks to Scrub Time as given.

**How the player follows the clock (Synchronous).** While playing, the player may drift up to 0.5 seconds from Current Time; at Rate 2 the tolerance doubles to 1 second. Beyond that, a small drift is corrected by briefly speeding up or slowing the player. A drift past the seek threshold makes it jump to the right time. The threshold is 1 second × the larger of 1 and |Rate|, capped at Duration minus the tolerance. While scrubbing, the player seeks to within 1/60 second of the scrub time.

**Scrubbing.** Scrub Time is in seconds. For Current Time it is limited to between 0 and Duration: with a 10-second video, Scrub Time 12 reports 10, and −3 reports 0. While the video has not loaded, Duration is 0, so Current Time reads 0.

**Disabled.** With Enable off, the layer is not rendered. Its playback state resets, so turning Enable back on starts from 0. Current Time, Duration and Natural Size output 0. Metering still outputs the layer's reference.

**Updating.** While any loop item is playing, the patch asks to evaluate again on the next frame. While paused, scrubbing or stopped, it doesn't schedule itself; it runs again when something else triggers an evaluation, such as an input changing.

**Auto size.** If Size is auto in both axes, the layer takes the video's Natural Size. If only one axis is auto, that axis is scaled to keep the video's aspect ratio against the fixed axis. Until the video has loaded, Natural Size is (0, 0) and nothing is adjusted.

**Fill Style.** Fill scales the video to cover the layer, keeping its aspect ratio and cropping the overflow. Fit scales it to fit inside, keeping its aspect ratio. Stretch fills the bounds exactly, distorting if needed.

**Clamped values.** Opacity, Volume and Shadow opacity are limited to 0–1 before they reach the renderer, so Volume 1.5 plays at 1. Shadow blur radius below 0 becomes 0. Rate has no limit.

**Audio metering.** Metering data is only produced while the video is playing at Rate exactly 1, not scrubbing, with a non-zero Volume, and while something (an Audio Metering patch) asks for it. At any other rate, the Audio Metering patch receives no data.

**Renderer paused.** When the renderer is not running, the player is stopped regardless of Play. The host can also mute video audio, in which case Volume is treated as 0.

## Examples

- **Background loop** - A muted, looping video set to Fill behind an onboarding screen
- **Scrub with a gesture** - Drive Scrub Time from a horizontal drag mapped across Duration, with Scrub on while dragging
- **Tap to play/pause** - Toggle Play from an Interaction tap through a Switch
- **Progress bar** - Divide Current Time by Duration to set the width of a progress fill
- **Slow motion or reverse** - Set Rate to 0.25 for slow motion or −1 to play backwards with Loop on
- **Sound-reactive visuals** - Wire Metering into Audio Metering and use its Volume to pulse a layer's scale
- **Timed overlays** - Use Synchronous playback so Current Time stays on the prototype clock, and show captions at set times

## Notes

- The library has two entries for this patch. "Video File" asks for a video file before inserting the layer. "Video Layer" inserts it with no video set. Dropping a video file onto the canvas also creates a Video File layer, named after the file. Its Video is set, its Size comes from the file's dimensions with aspect ratio locked, and it is positioned at the drop point.
- A Z Index input is added after Position Type only when the Z Index preference is turned on; it is absent otherwise.
- For a streamed video from a URL, use Video Stream. To read duration and current time from a layer by reference, use Video Info. The Video patch holds a single video asset.
- The editor classifies this patch as a device-API patch. In the engine, the patch itself makes no device call: playback and sound are produced by the renderer from the layer's settings.

## JavaScript

```javascript
// Per loop item, once per frame. Mirrors the Synchronous clock; Asynchronous
// replaces currentTime with the player's own time (unless scrubbing).
function stepVideo(state, now, { play, rate, loop, scrub, scrubTime, playback }, player, videoChanged) {
  const duration = player.duration || 0;          // 0 until loaded
  let { playing, currentTime } = state;

  if (scrub) {
    playing = false;
    currentTime = Math.min(Math.max(scrubTime, 0), duration);
  } else if (play && rate !== 0) {
    if (playing) currentTime += (now - state.lastTime) * rate;
    else playing = true;                          // first frame: start, don't advance
    if (rate > 0 && duration > 0 && currentTime >= duration) currentTime = loop ? 0 : duration;
    if (rate < 0 && currentTime <= 0) currentTime = loop ? duration : 0;
  } else {
    playing = false;                              // paused: hold currentTime
  }

  if (!scrub) {
    if (videoChanged) currentTime = 0;
    if (playback === 1 /* Asynchronous */) currentTime = player.currentTime;
  }

  Object.assign(state, { playing, currentTime, lastTime: now });
  return { currentTime, duration, naturalSize: [player.videoWidth || 0, player.videoHeight || 0] };
}
// HTML analogy: <video playbackRate loop volume style="object-fit: cover|contain|fill">
```

## Swift

```swift
import AVKit
import SwiftUI

// Asynchronous mode ≈ letting AVPlayer run on its own clock.
struct VideoFileLayer: View {
    let player: AVPlayer
    var play = true
    var rate: Float = 1
    var volume: Float = 1            // clamped to 0...1
    var scrub = false
    var scrubTime: Double = 0

    var body: some View {
        VideoPlayer(player: player)
            .onChange(of: play) { _ in apply() }
            .onChange(of: scrub) { _ in apply() }
            .onChange(of: scrubTime) { _ in apply() }
            .onAppear(perform: apply)
    }

    private func apply() {
        player.volume = min(max(volume, 0), 1)
        if scrub {
            player.rate = 0
            player.seek(to: CMTime(seconds: scrubTime, preferredTimescale: 600),
                        toleranceBefore: CMTime(seconds: 1.0 / 60, preferredTimescale: 600),
                        toleranceAfter: CMTime(seconds: 1.0 / 60, preferredTimescale: 600))
        } else {
            player.rate = play ? rate : 0   // negative rate plays backwards
        }
    }
}
// Fill Style ↔ AVPlayerLayer.videoGravity: Fill = .resizeAspectFill, Fit = .resizeAspect, Stretch = .resize
```

## Sample

```json
{
  "identifier": 3336739661144816424,
  "builtin": "VIDEO_LAYER",
  "prototype": "builtin.layer.video",
  "layerHierarchy": {"identifier": 0},
  "name": "Video File",
  "inputs": [
    {"identifier": 0, "tag": 1, "name": "Enable", "typeInfo": {"type": "BOOLEAN", "subtype": 0}, "defaultValue": {"type": "BOOLEAN", "boolVal": true}, "editorData": {"type": "MAP", "mapVal": []}, "loopBehavior": "Default", "virtualPortID": 0},
    {"identifier": 0, "tag": 2, "name": "Position", "typeInfo": {"type": "VEC3", "subtype": 1}, "defaultValue": {"type": "VEC3", "float3Val": {"x": 0.0, "y": 0.0, "z": 0.0}}, "editorData": {"type": "MAP", "mapVal": []}, "loopBehavior": "Default", "virtualPortID": 0},
    {"identifier": 0, "tag": 30, "name": "Position Type", "typeInfo": {"type": "INTEGER", "subtype": 3}, "defaultValue": {"type": "INTEGER", "intVal": 0}, "editorData": {"type": "MAP", "mapVal": [
      {"key": "enumOptions", "value": {"type": "ARRAY", "arrayVal": {"value": [{"type": "STRING", "strVal": "Relative"}, {"type": "STRING", "strVal": "Absolute"}]}}},
      {"key": "hiddenName", "value": {"type": "BOOLEAN", "boolVal": true}}
    ]}, "loopBehavior": "Default", "virtualPortID": 0},
    {"identifier": 0, "tag": 3, "name": "Size", "typeInfo": {"type": "DIMENSION_VEC2", "subtype": 0}, "defaultValue": {"type": "DIMENSION_VEC2", "dimensionVec2Val": {"x": {"type": "FIXED", "value": 300.0}, "y": {"type": "FIXED", "value": 300.0}}}, "editorData": {"type": "MAP", "mapVal": []}, "loopBehavior": "Default", "virtualPortID": 0},
    {"identifier": 0, "tag": 14, "name": "Anchor", "typeInfo": {"type": "VEC2", "subtype": 5}, "defaultValue": {"type": "VEC2", "float2Val": {"x": 0.0, "y": 0.0}}, "editorData": {"type": "MAP", "mapVal": []}, "loopBehavior": "Default", "virtualPortID": 0},
    {"identifier": 0, "tag": 23, "name": "Video", "typeInfo": {"type": "VIDEO", "subtype": 0}, "defaultValue": {"type": "VIDEO", "intVal": 0}, "editorData": {"type": "MAP", "mapVal": []}, "loopBehavior": "Default", "virtualPortID": 0},
    {"identifier": 0, "tag": 26, "name": "Fill Style", "typeInfo": {"type": "INTEGER", "subtype": 2}, "defaultValue": {"type": "INTEGER", "intVal": 0}, "editorData": {"type": "MAP", "mapVal": [
      {"key": "enumOptions", "value": {"type": "ARRAY", "arrayVal": {"value": [{"type": "STRING", "strVal": "Fill"}, {"type": "STRING", "strVal": "Fit"}, {"type": "STRING", "strVal": "Stretch"}]}}}
    ]}, "loopBehavior": "Default", "virtualPortID": 0},
    {"identifier": 0, "tag": 141, "name": "Play", "typeInfo": {"type": "BOOLEAN", "subtype": 0}, "defaultValue": {"type": "BOOLEAN", "boolVal": true}, "editorData": {"type": "MAP", "mapVal": []}, "loopBehavior": "Default", "virtualPortID": 0},
    {"identifier": 0, "tag": 7, "name": "Opacity", "typeInfo": {"type": "FLOAT", "subtype": 6, "minimumValue": {"type": "FLOAT", "floatVal": 0.0}, "maximumValue": {"type": "FLOAT", "floatVal": 1.0}}, "defaultValue": {"type": "FLOAT", "floatVal": 1.0}, "editorData": {"type": "MAP", "mapVal": []}, "loopBehavior": "Default", "virtualPortID": 0},
    {"identifier": 0, "tag": 24, "name": "Radius", "typeInfo": {"type": "VEC4", "subtype": 13, "autoSentinelValue": {"type": "INTEGER", "intVal": -10000}, "dependencyVector": [0, 0, 0, 2]}, "defaultValue": {"type": "VEC4", "float4Val": {"x": 0.0, "y": -10000.0, "z": -10000.0, "w": -10000.0}}, "editorData": {"type": "MAP", "mapVal": []}, "loopBehavior": "Default", "virtualPortID": 0},
    {"identifier": 0, "tag": 40, "name": "Smoothing", "typeInfo": {"type": "BOOLEAN", "subtype": 0}, "defaultValue": {"type": "BOOLEAN", "boolVal": false}, "editorData": {"type": "MAP", "mapVal": []}, "loopBehavior": "Default", "virtualPortID": 0},
    {"identifier": 0, "tag": 144, "name": "Rate", "typeInfo": {"type": "FLOAT", "subtype": 6}, "defaultValue": {"type": "FLOAT", "floatVal": 1.0}, "editorData": {"type": "MAP", "mapVal": [{"key": "category", "value": {"type": "STRING", "strVal": "Playback"}}]}, "loopBehavior": "Default", "virtualPortID": 0},
    {"identifier": 0, "tag": 145, "name": "Loop", "typeInfo": {"type": "BOOLEAN", "subtype": 0}, "defaultValue": {"type": "FLOAT", "floatVal": 1.0}, "editorData": {"type": "MAP", "mapVal": [{"key": "category", "value": {"type": "STRING", "strVal": "Playback"}}]}, "loopBehavior": "Default", "virtualPortID": 0},
    {"identifier": 0, "tag": 142, "name": "Scrub", "typeInfo": {"type": "BOOLEAN", "subtype": 0}, "defaultValue": {"type": "BOOLEAN", "boolVal": false}, "editorData": {"type": "MAP", "mapVal": [{"key": "category", "value": {"type": "STRING", "strVal": "Playback"}}]}, "loopBehavior": "Default", "virtualPortID": 0},
    {"identifier": 0, "tag": 143, "name": "Scrub Time", "typeInfo": {"type": "FLOAT", "subtype": 7}, "defaultValue": {"type": "FLOAT", "floatVal": 0.0}, "editorData": {"type": "MAP", "mapVal": [{"key": "category", "value": {"type": "STRING", "strVal": "Playback"}}]}, "loopBehavior": "Default", "virtualPortID": 0},
    {"identifier": 0, "tag": 146, "name": "Volume", "typeInfo": {"type": "FLOAT", "subtype": 6, "minimumValue": {"type": "FLOAT", "floatVal": 0.0}, "maximumValue": {"type": "FLOAT", "floatVal": 1.0}}, "defaultValue": {"type": "FLOAT", "floatVal": 1.0}, "editorData": {"type": "MAP", "mapVal": [{"key": "category", "value": {"type": "STRING", "strVal": "Playback"}}]}, "loopBehavior": "Default", "virtualPortID": 0},
    {"identifier": 0, "tag": 147, "name": "Playback", "typeInfo": {"type": "INTEGER", "subtype": 2}, "defaultValue": {"type": "INTEGER", "intVal": 1}, "editorData": {"type": "MAP", "mapVal": [
      {"key": "category", "value": {"type": "STRING", "strVal": "Playback"}},
      {"key": "enumOptions", "value": {"type": "ARRAY", "arrayVal": {"value": [{"type": "STRING", "strVal": "Synchronous"}, {"type": "STRING", "strVal": "Asynchronous"}]}}}
    ]}, "loopBehavior": "Default", "virtualPortID": 0},
    {"identifier": 0, "tag": 405, "name": "Margin", "typeInfo": {"type": "VEC4", "subtype": 12}, "defaultValue": {"type": "VEC4", "float4Val": {"x": 0.0, "y": 0.0, "z": 0.0, "w": 0.0}}, "editorData": {"type": "MAP", "mapVal": [{"key": "category", "value": {"type": "STRING", "strVal": "Layout"}}]}, "loopBehavior": "Default", "virtualPortID": 0},
    {"identifier": 0, "tag": 18, "name": "Color", "typeInfo": {"type": "COLOR", "subtype": 0}, "defaultValue": {"type": "COLOR", "gradientColorVal": {"gradientStops": [{"position": 0.0, "color": {"x": 0.0, "y": 0.0, "z": 0.0, "w": 1.0}}], "type": "NONE", "startPosition": {"x": 0.0, "y": 0.0}, "endPosition": {"x": 1.0, "y": 1.0}, "ratio": 1}}, "editorData": {"type": "MAP", "mapVal": [{"key": "category", "value": {"type": "STRING", "strVal": "Stroke"}}]}, "loopBehavior": "Default", "virtualPortID": 0},
    {"identifier": 0, "tag": 20, "name": "Width", "typeInfo": {"type": "FLOAT", "subtype": 2}, "defaultValue": {"type": "FLOAT", "floatVal": 0.0}, "editorData": {"type": "MAP", "mapVal": [{"key": "category", "value": {"type": "STRING", "strVal": "Stroke"}}]}, "loopBehavior": "Default", "virtualPortID": 0},
    {"identifier": 0, "tag": 21, "name": "Start", "typeInfo": {"type": "FLOAT", "subtype": 6}, "defaultValue": {"type": "FLOAT", "floatVal": 0.0}, "editorData": {"type": "MAP", "mapVal": [{"key": "category", "value": {"type": "STRING", "strVal": "Stroke"}}]}, "loopBehavior": "Default", "virtualPortID": 0},
    {"identifier": 0, "tag": 22, "name": "End", "typeInfo": {"type": "FLOAT", "subtype": 6}, "defaultValue": {"type": "FLOAT", "floatVal": 1.0}, "editorData": {"type": "MAP", "mapVal": [{"key": "category", "value": {"type": "STRING", "strVal": "Stroke"}}]}, "loopBehavior": "Default", "virtualPortID": 0},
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
    {"identifier": 0, "tag": 160, "name": "Color", "typeInfo": {"type": "COLOR", "subtype": 1}, "defaultValue": {"type": "COLOR", "gradientColorVal": {"gradientStops": [{"position": 0.0, "color": {"x": 0.0, "y": 0.0, "z": 0.0, "w": 1.0}}], "type": "NONE", "startPosition": {"x": 0.0, "y": 0.0}, "endPosition": {"x": 1.0, "y": 1.0}, "ratio": 1}}, "editorData": {"type": "MAP", "mapVal": [{"key": "category", "value": {"type": "STRING", "strVal": "Shadow"}}]}, "loopBehavior": "Default", "virtualPortID": 0},
    {"identifier": 0, "tag": 161, "name": "Opacity", "typeInfo": {"type": "FLOAT", "subtype": 6, "minimumValue": {"type": "FLOAT", "floatVal": 0.0}, "maximumValue": {"type": "FLOAT", "floatVal": 1.0}}, "defaultValue": {"type": "INTEGER", "intVal": 0}, "editorData": {"type": "MAP", "mapVal": [{"key": "category", "value": {"type": "STRING", "strVal": "Shadow"}}]}, "loopBehavior": "Default", "virtualPortID": 0},
    {"identifier": 0, "tag": 163, "name": "Radius", "typeInfo": {"type": "FLOAT", "subtype": 0, "minimumValue": {"type": "INTEGER", "intVal": 0}}, "defaultValue": {"type": "INTEGER", "intVal": 1}, "editorData": {"type": "MAP", "mapVal": [{"key": "category", "value": {"type": "STRING", "strVal": "Shadow"}}]}, "loopBehavior": "Default", "virtualPortID": 0},
    {"identifier": 0, "tag": 162, "name": "Offset", "typeInfo": {"type": "VEC2", "subtype": 1}, "defaultValue": {"type": "VEC2", "float2Val": {"x": 0.0, "y": 0.0}}, "editorData": {"type": "MAP", "mapVal": [{"key": "category", "value": {"type": "STRING", "strVal": "Shadow"}}]}, "loopBehavior": "Default", "virtualPortID": 0},
    {"identifier": 0, "tag": 13, "name": "Scale", "typeInfo": {"type": "VEC3", "subtype": 6, "autoSentinelValue": {"type": "INTEGER", "intVal": -10000}, "dependencyVector": [0, 0, 0]}, "defaultValue": {"type": "VEC3", "float3Val": {"x": 1.0, "y": -10000.0, "z": -10000.0}}, "editorData": {"type": "MAP", "mapVal": [{"key": "category", "value": {"type": "STRING", "strVal": "Transform"}}]}, "loopBehavior": "Default", "virtualPortID": 0},
    {"identifier": 0, "tag": 4, "name": "Rotation", "typeInfo": {"type": "VEC3", "subtype": 3}, "defaultValue": {"type": "VEC3", "float3Val": {"x": 0.0, "y": 0.0, "z": 0.0}}, "editorData": {"type": "MAP", "mapVal": [{"key": "category", "value": {"type": "STRING", "strVal": "Transform"}}]}, "loopBehavior": "Default", "virtualPortID": 0},
    {"identifier": 0, "tag": 5, "name": "Pivot", "typeInfo": {"type": "VEC3", "subtype": 5}, "defaultValue": {"type": "VEC3", "float3Val": {"x": 0.5, "y": 0.5, "z": 0.0}}, "editorData": {"type": "MAP", "mapVal": [{"key": "category", "value": {"type": "STRING", "strVal": "Transform"}}]}, "loopBehavior": "Default", "virtualPortID": 0},
    {"identifier": 0, "tag": 38, "name": "Blend Mode", "typeInfo": {"type": "INTEGER", "subtype": 2}, "defaultValue": {"type": "INTEGER", "intVal": 0}, "editorData": {"type": "MAP", "mapVal": [
      {"key": "category", "value": {"type": "STRING", "strVal": "Filters"}},
      {"key": "enumOptions", "value": {"type": "ARRAY", "arrayVal": {"value": [
        {"type": "STRING", "strVal": "Normal"}, {"type": "STRING", "strVal": "Darken"}, {"type": "STRING", "strVal": "Multiply"}, {"type": "STRING", "strVal": "Color Burn"},
        {"type": "STRING", "strVal": "Lighten"}, {"type": "STRING", "strVal": "Screen"}, {"type": "STRING", "strVal": "Color Dodge"}, {"type": "STRING", "strVal": "Overlay"},
        {"type": "STRING", "strVal": "Soft Light"}, {"type": "STRING", "strVal": "Hard Light"}, {"type": "STRING", "strVal": "Difference"}, {"type": "STRING", "strVal": "Exclusion"},
        {"type": "STRING", "strVal": "Hue"}, {"type": "STRING", "strVal": "Saturation"}, {"type": "STRING", "strVal": "Color"}, {"type": "STRING", "strVal": "Luminosity"},
        {"type": "STRING", "strVal": "Plus Lighter"}, {"type": "STRING", "strVal": "Plus Darker"}
      ]}}}
    ]}, "loopBehavior": "Default", "virtualPortID": 0},
    {"identifier": 0, "tag": 39, "name": "Effects", "typeInfo": {"type": "LAYER_EFFECTS", "subtype": 0}, "defaultValue": {"type": "LAYER_EFFECTS", "layerEffectsVal": {}}, "editorData": {"type": "MAP", "mapVal": [{"key": "category", "value": {"type": "STRING", "strVal": "Filters"}}]}, "loopBehavior": "Default", "virtualPortID": 0}
  ],
  "outputs": [
    {"identifier": 0, "tag": 1001, "name": "Current Time", "typeInfo": {"type": "FLOAT", "subtype": 7}, "defaultValue": {"type": "FLOAT", "floatVal": 0.0}, "editorData": {"type": "MAP", "mapVal": []}, "loopBehavior": "Default", "virtualPortID": 0},
    {"identifier": 0, "tag": 1002, "name": "Duration", "typeInfo": {"type": "FLOAT", "subtype": 7}, "defaultValue": {"type": "FLOAT", "floatVal": 0.0}, "editorData": {"type": "MAP", "mapVal": []}, "loopBehavior": "Default", "virtualPortID": 0},
    {"identifier": 0, "tag": 1004, "name": "Natural Size", "typeInfo": {"type": "VEC2", "subtype": 2}, "defaultValue": {"type": "VEC2", "float2Val": {"x": 0.0, "y": 0.0}}, "editorData": {"type": "MAP", "mapVal": []}, "loopBehavior": "Default", "virtualPortID": 0},
    {"identifier": 0, "tag": 1005, "name": "Metering", "typeInfo": {"type": "PATCH_INDEX_PATH", "subtype": 1}, "defaultValue": {"type": "PATCH_INDEX_PATH", "patchIndexPathVal": {}}, "editorData": {"type": "MAP", "mapVal": []}, "loopBehavior": "Default", "virtualPortID": 0}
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
            {"key": "tags", "value": {"type": "ARRAY", "arrayVal": {"value": [{"type": "STRING", "strVal": "mediaLayer"}]}}}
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
  "title": "builtin.layer.video instance",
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
      "const": "VIDEO_LAYER"
    },
    "prototype": {
      "const": "builtin.layer.video"
    },
    "name": {
      "type": "string",
      "default": "Video File"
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
              "description": "Shows the layer and runs its playback; off hides it, resets its playback clock and zeroes Current Time, Duration and Natural Size"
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
              "description": "Where the layer sits (x, y, z), measured from the point Anchor picks"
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
              "description": "Whether the parent's layout places the layer or its own Position does: `0 Relative, 1 Absolute`"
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
              "description": "Width and height of the layer; an auto axis follows the video's natural size"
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
              "description": "The point on the layer, and on its parent, that Position is measured from"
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
              "const": "Video",
              "description": "The video file to play"
            },
            "typeInfo": {
              "type": "object",
              "required": [
                "type"
              ],
              "properties": {
                "type": {
                  "const": "VIDEO"
                },
                "subtype": {
                  "const": 0
                }
              }
            },
            "tag": {
              "const": 23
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
              "description": "How the video fits the layer's bounds: `0 Fill, 1 Fit, 2 Stretch`"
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
              "const": "Play",
              "description": "Plays while on, pauses at the current time while off"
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
              "const": 141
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
              "description": "Layer opacity, clamped to 0\u20131"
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
              "description": "Corner radius per corner (top-left, top-right, bottom-left, bottom-right); auto corners copy another corner"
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
              "description": "Uses smooth (continuous) corner curves for Radius"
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
              "const": "Rate",
              "description": "Playback speed multiplier: 1 is normal, 0 stops, negative plays backwards"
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
              "const": 144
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
              "const": "Loop",
              "description": "Starts over from the other end on reaching the end, instead of stopping"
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
              "const": 145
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
              "const": "Scrub",
              "description": "While on, stops playback and shows the frame at Scrub Time"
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
              "const": 142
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
              "const": "Scrub Time",
              "description": "The time in seconds to show while Scrub is on"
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
                  "const": 7
                }
              }
            },
            "tag": {
              "const": 143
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
              "const": "Volume",
              "description": "Audio volume of the video's sound track, clamped to 0\u20131"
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
              "const": 146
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
              "const": "Playback",
              "description": "Which clock sets the playback time: `0 Synchronous` (the prototype's clock, with the player kept in sync), `1 Asynchronous` (the video player's own clock)"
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
              "const": 147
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
              "description": "Space kept around the layer when a parent layout arranges it"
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
              "description": "Stroke start, as a fraction of the outline"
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
              "description": "Stroke end, as a fraction of the outline"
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
              "description": "Stroke end style: `0 Butt, 1 Round, 2 Square`"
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
              "description": "Stroke corner style: `0 Miter, 1 Round, 2 Bevel`"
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
              "description": "Stroke placement relative to the layer edge: `0 Inside, 1 Center, 2 Outside`"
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
              "description": "Shadow opacity, clamped to 0\u20131; at 0 no shadow shows"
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
              "description": "Shadow blur radius; values below 0 become 0"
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
              "description": "Shadow offset (x, y) from the layer"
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
              "description": "Transform scale (x, y, z); auto Y and Z copy X"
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
              "description": "Transform rotation around the x, y and z axes"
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
              "description": "Transform origin for Rotation and Scale; (0.5, 0.5) is the center"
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
              "description": "How the layer blends with what is behind it: `0 Normal, 1 Darken, 2 Multiply, 3 Color Burn, 4 Lighten, 5 Screen, 6 Color Dodge, 7 Overlay, 8 Soft Light, 9 Hard Light, 10 Difference, 11 Exclusion, 12 Hue, 13 Saturation, 14 Color, 15 Luminosity, 16 Plus Lighter, 17 Plus Darker`"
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
              "description": "Layer effects applied to the layer's contents"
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
              "const": "Current Time",
              "description": "Playback position in seconds; 0 while disabled"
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
                  "const": 7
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
              "const": "Duration",
              "description": "Length of the loaded video in seconds; 0 until it loads or while disabled"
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
                  "const": 7
                }
              }
            },
            "tag": {
              "const": 1002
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
              "description": "The video's own width and height as the player reports them; (0, 0) until it loads or while disabled"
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
            "typeInfo",
            "tag"
          ],
          "properties": {
            "name": {
              "const": "Metering",
              "description": "A reference to this layer's audio, for an Audio Metering patch to read levels from"
            },
            "typeInfo": {
              "type": "object",
              "required": [
                "type",
                "subtype"
              ],
              "properties": {
                "type": {
                  "const": "PATCH_INDEX_PATH"
                },
                "subtype": {
                  "const": 1
                }
              }
            },
            "tag": {
              "const": 1005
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
