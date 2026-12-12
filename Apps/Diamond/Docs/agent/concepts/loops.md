---
title: Loops
description: A list of values on one wire. Patches run once per item, turning one layer into rows, grids, feeds and repeated components.
---

A loop is a list of values carried on one wire. Every patch it reaches runs once per item and passes a loop on, so everything downstream is looped too. That's how one layer becomes many: rows, grids, feeds and repeated components.

> **Note:** Every value is already a loop, usually of one item, which is why any patch can be looped without a special version.

## Making loops

**Dozens of patches make loops; search "loop" for all of them.**

| Start from | Patch |
|---|---|
| a count | **Loop** |
| values you type or wire | **Loop Builder** |
| a JSON array | **Loop Over Array** |
| text | **Split Text** |

## Loop counts and indexes

**Items count from 0, and the longest loop sets the count.**

- Every loop patch outputs an **Index**; **Loop Count** gives the number of items.
- Shorter loops repeat from the start, and a single value repeats for every item: six positions and two colors make six layers in alternating colors.

## Identifying loops

**Green cables carry loops.**

- Click a looped output to see every item; hover one to see the graph for that item.

## Everything a loop reaches is looped

**Each patch a loop reaches runs once per item and outputs a loop, until something reduces it.**

- Wire a loop into one layer's Position, and that layer and every patch after it run once per copy.

## Loops and layout

**Copies of a looped layer stack until a looped Position or a layout group spreads them out.**

- **Looped Position:** compute it from the Index, or use **Grid Layout** for rows and columns. Suits fans, piles and per-item animation.
- **Layout group:** a Group with Layout on arranges the copies as a list or grid, and ignores Position. See Layout.

## Modifying loops

**Any patch applied to a loop gives a new loop; loop patches reshape it further.**

For example, to keep the last two items of a five-item loop: **Loop** (Count 5) → **Greater Than** (Index > 2) gives false, false, false, true, true → **Loop Filter** with that as Include keeps 3, 4.

| To | Use |
|---|---|
| keep items that pass a test | **Loop Filter** |
| pick, reorder or repeat by index | **Loop Select** |
| combine loops end to end | **Loop Join** |
| reverse, remove duplicates | **Loop Reverse**, **Loop Dedupe** |
| turn values into running offsets | **Running Total** |
| edit on each pulse | Loop Insert, Loop Insert at End, Loop Remove, Loop Remove Last, Loop Replace, Loop Shuffle |
| sort, slice or look up | convert to JSON and back (see Loops and JSON) |

## Reducing loops

**Summarize a loop as one value; narrow it with Loop Filter or Loop Select.**

| To get | Use |
|---|---|
| how many | **Loop Count** |
| a total | **Loop Sum** |
| whether any is true | **Loop Any** |

## Loops and interactions

**A looped layer reports one interaction per copy.**

- **Loop Option Switch** gives the index of the copy tapped last; feed it to Loop Select for that item's value.

## State per item

**Each item keeps its own state, tied to its index in the loop.**

- A looped Switch keeps an on/off state for each item, and looped animations move independently.
- Reorder the loop and the state stays at each index, not with the item.

## Loops and components

**Loop behavior decides whether a loop repeats the component or goes inside it.**

| Loop behavior | Result |
|---|---|
| **Loop the Component** (default) | one instance per item |
| **Pass into Component** | the whole loop goes inside every instance |

- Set it per input in the Component Info popover.
- Use both for a loop of loops: the outer loop makes the instances, the inner loop repeats inside each.
- Outputs flatten: 5 instances × 5 items come out as one 25-item loop.

## Loops and JSON

**Move freely between loops and JSON arrays, using whichever is easier at each step.**

Loops suit rendering and per-item work; JSON suits whole-set operations like sorting, slicing, lookup by key, and requests or scripts. Experienced builders build JSON with loops, shape it as JSON, then break it back into loops for the final layers.

| Direction | Patch |
|---|---|
| JSON array → loop | **Loop Over Array** |
| loop → JSON array | **Loop to Array** |

- Array patches include Array Sort, Subarray, Array Join and Value at Index; search "array" for more.
- Nested arrays become loops of loops through components.

## The 1,000 limit

**Loops stop at 1,000 items, silently.**

- To go further, loop a component that contains a loop.

## Patterns

**Loop › Index, Option, Choose, Switch, Any, Sum, Random, Rating, Replace, Transform, Delay, Pile, Expand** · **Layer › List** · **Navigation › Grid**

## In the code

| For | See |
|---|---|
| Ports hold loops | `xplat/diamond/foundation/foundation/Loop.h`, `LoopBasedVector.h` |
| 1,000 limit | `xplat/diamond/foundation/foundation/LoopDefs.h` (`LoopMaxCount`) |
| Mismatched lengths, negative indices | `xplat/diamond/foundation/foundation/LoopUtils.cpp` |
| Loop patches | `xplat/diamond/Engine/Engine/builtins/spread_patches.h`, `spread_patches.cpp`, `loop_mutation_patches.h` |
| State per item | `xplat/diamond/Engine/Engine/evaluator/IPatchEvaluationContext.h` (`stateAtLoopIndex`) |

## Investigate with the MCP

| To | Call |
|---|---|
| find a loop patch | `describe` with `search: "loop"` |
| count a patch's items | `runtime_values`: `loopCount` |
| see every item of a port | `runtime_values` with `fullLoops` |
| see one item | `runtime_values` with `loopIndex` |
| read an input's loop behavior | `read` of the component: `loopBehavior` |
| go to one instance | `show` with `path` and its `loopIndex` |
| see where copies landed | `render_tree`: each copy with its `loop` index |
