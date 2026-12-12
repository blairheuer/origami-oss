---
title: Graph evaluation
description: How Origami runs the patch graph each frame: in what order, how feedback connections carry a value into the next frame, and how patches remember earlier values.
---

Each frame, Origami runs values through the patch graph, passing each patch's outputs to the inputs of the next.

> **Note:** Wiring a patch's output back into an earlier input isn't an error. It's one way Origami remembers values from one frame to the next.

## Frames

**A prototype runs on its own clock, one evaluation per frame.**

- **Frame rate** follows the display and drops under load.
- **Elapsed time** is real seconds since the prototype started. Dropped frames add a longer step; the frame count still goes up by one.
- **Pausing** stops the clock. Restarting resets it to 0.

## Dependency order

**Within a frame, each patch runs after the patches it reads from.**

- **Canvas position** and the order patches were added don't matter.
- **A changed value** reaches everything downstream of it on the same frame.

## Feedback connections

**A feedback connection wires an output back into an earlier input. It carries the previous frame's value.**

- **Next frame:** a patch computes its outputs from its inputs, so an output wired back into an input arrives there on the next frame.
- **Starting value:** the type's empty value (0, empty text, false), not a value typed into the port.
- **Through one more patch, by convention:** a wire into a patch's own input is hard to see and edit, and can't be drawn with the mouse.
- **Not an Origami loop:** loops (lists of values) are a separate concept and pass through any patch.

## Frame rate and timing

**Per-frame steps speed up and slow down with the frame rate. Time-based patches don't.**

- **Per-frame steps:** a feedback connection that adds a fixed amount each frame changes as fast as the frames arrive.
- **Time-based patches** measure real seconds, so their timing holds at any frame rate.
  - **Find:** `describe` with `search`, e.g. "animation", "repeat", "delay".
  - **Examples:** Classic Animation, Pop Animation, Repeating Animation, Repeating Pulse, Delay, Stopwatch.

## Stateful patches

**Most patches use only their current inputs. Stateful patches also remember earlier values.**

- **Patch documents** mark them `stateful: true`.
  - **Find:** `describe` with `search`, then check `stateful` in the patch document.
  - **Examples:** Switch, Counter, Sample and Hold, Delay 1, Pulse on Change, the animation patches.
- **Each loop item** keeps its own state; see `loops.md`.

## Easy to miss

- **Delay 1** outputs its input's value from the previous evaluation: the same one-frame delay as a feedback connection, without the wiring. Its first output is the empty value.
- **A Splitter** delays a frame only when it closes a feedback connection. In a straight chain it passes the current value.
- **JavaScript patches** run `evaluate` only when an input changes, unless the script sets `alwaysNeedsToEvaluate`.

## In the code

| For | See |
|---|---|
| Dependency order; breaking feedback cycles | `xplat/diamond/Engine/Engine/evaluator/topological_sort.h`, `topological_sort.cpp` (`BackwardsEdges`) |
| The prototype clock | `xplat/diamond/Engine/Engine/evaluation/EvalFrameState.cpp` (`step`) |
| Changed inputs, running again next frame | `xplat/diamond/Engine/Engine/evaluator/IPatchEvaluationContext.h` (`isDirtyAtLoopIndex`, `scheduleOnRunLoopNextFrame`) |
| Delay 1 | `xplat/diamond/Engine/Engine/builtins/DelayOnePatch.h` |

## Investigate with the MCP

| To | Call |
|---|---|
| find patches for a job | `describe` with `search` |
| tell which frame a reading came from | `runtime_values`: compare `frame` across two reads |
| see a value over time | a Debug Output Log patch, then `logs` |
| keep a background prototype running | `set_paused` |
| start again from frame 0 | `restart_prototype` |
