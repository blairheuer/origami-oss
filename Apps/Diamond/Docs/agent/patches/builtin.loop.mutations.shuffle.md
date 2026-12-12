---
name: Loop Shuffle
prototype: builtin.loop.mutations.shuffle
category: Loops
layer: false
container: false
stateful: true
deviceFunction: false
component: false
variableType: true
keywords: [shuffle, randomize, random order, scramble, permute, permutation, reorder, mix up, loop, list, array, deck, cards]
aliases: []
shortcut: null
libraryTags: []
availableInComponentsOnly: false
---

## Short Description

Put a loop's items in a random order each time a pulse fires.

## Pseudocode

```
loopShuffle(loop, shufflePulse) -> loopChanged ? loop : previousOutput, randomly permuted when shufflePulse fires  // order holds until the next pulse or input change
```

## Description

Loop Shuffle randomly reorders the items of a loop when its Shuffle pulse fires. It keeps that order until the next pulse or until the incoming loop changes. Any change to the incoming loop resets the output to the incoming order. It works with loops of any type, including numbers, text, colors, images and layers, and it also outputs a matching 0, 1, 2 … index loop.

## Ports

### Inputs

| Name    | Type     | typeInfo                    | Default       | Loop            | Category | Description                                                                 | Tag |
|---------|----------|-----------------------------|---------------|-----------------|----------|-----------------------------------------------------------------------------|-----|
| Loop    | variable | `<T>` variable              | `<T> default` | Pass into Patch |          | The loop to shuffle. Any change to its value resets the output to this order | 100 |
| Value   | variable | `<T>` variable              | `<T> default` | Pass into Patch |          | Hidden and ignored. Shared with other loop-editing patches, not used by Shuffle | 200 |
| Index   | Index    | `INTEGER`                   | 0             | Pass into Patch |          | Hidden and ignored. Shared with other loop-editing patches, not used by Shuffle | 300 |
| Shuffle | Pulse    | `BOOLEAN` subtype 1 (Pulse) | false         | Pass into Patch |          | Randomly reorders the current output loop each time it fires                | 400 |

### Outputs

| Name  | Type       | typeInfo                         | Default | Category | Description                                                     | Tag  |
|-------|------------|----------------------------------|---------|----------|-----------------------------------------------------------------|------|
| Loop  | variable   | `<T>` variable                   |         |          | The items in their current order: shuffled, or as they came in  | 1000 |
| Index | Loop Index | `INTEGER` subtype 1 (Loop Index) |         |          | 0, 1, 2 … one per output item, counting positions in output order | 2000 |

### Variable types available

| Type | typeInfo |
|------|----------|
| 3D Model | `MODEL_3D` subtype 0 |
| Anchor | `VEC2` subtype 5 |
| Bezier | `PATH` subtype 0 |
| Boolean | `BOOLEAN` subtype 0 |
| Color | `COLOR` subtype 0 |
| Color (solid only) | `COLOR` subtype 1 |
| Connection | `PATCH_INDEX_PATH` subtype 1 |
| Corner Radius | `VEC4` subtype 13 |
| Edges | `VEC4` subtype 12 |
| Image | `IMAGE` subtype 0 |
| Index | `INTEGER` subtype 0 |
| JSON | `UNSTRUCTURED` subtype 0 |
| Keyframes | `KEYFRAMES` subtype 0 |
| Layer | `UNSTRUCTURED` subtype 1 |
| Layer Effects | `LAYER_EFFECTS` subtype 0 |
| Lottie Animation | `LOTTIE_ANIMATION` subtype 0 |
| Number | `FLOAT` subtype 0 |
| Photo Library Asset | `PHOTO_LIBRARY_ASSET` subtype 0 |
| Point 3D | `VEC3` subtype 0 |
| Point 4D | `VEC4` subtype 0 |
| Position | `VEC2` subtype 1 |
| Progress | `FLOAT` subtype 6 |
| Pulse | `BOOLEAN` subtype 1 |
| Raw Data | `RAW_DATA` subtype 0 |
| Size | `DIMENSION_VEC2` subtype 0 |
| Size Axis | `DIMENSION` subtype 0 |
| Sound | `SOUND` subtype 0 |
| Space Axis | `SPACING` subtype 0 |
| Spacing | `SPACING_VEC2` subtype 0 |
| Spark Effect | `SPARK_EFFECT` subtype 0 |
| Text | `STRING` subtype 0 |
| Video | `VIDEO` subtype 0 |

## Port Notes

**Variable-type**: the Loop input, the hidden Value input and the Loop output always share one type and subtype, set by the patch's type choice. The Loop input sets the patch's type. Index (input), Shuffle and the Index output have fixed types.

<!-- schema-trait: is_any_type -->

**Whole-loop patch**: the patch runs once per evaluation over the entire Loop input. It does not loop per item. The Loop output's length always equals the Loop input's length. The Index output always has the same length as the Loop output.

**Shuffle reads one value**: only the first item of the Shuffle input is checked for true. A change anywhere in a loop of pulses still counts as the Shuffle input changing, so while the first item is true, a change to a later item fires another shuffle.

**Hidden ports**: this patch shares its port layout with the other loop-editing patches. Value and Index are hidden in the editor and play no part in shuffling.

## How It Works

The patch holds on to its last output. On each evaluation it starts from one of two loops:

- **The Loop input changed this frame**: it starts from the Loop input as given, in the original order.
- **The Loop input did not change**: it starts from its own previous output, keeping any earlier shuffle.

When Shuffle fires, the starting loop is put into a new random order and written to the output. When Shuffle does not fire, the starting loop is written out unchanged. As a result:

- Each pulse reshuffles the already shuffled order. It does not start again from the input. With input `[A, B, C, D]`, the first pulse might give `[C, A, D, B]`, and the next pulse rearranges `[C, A, D, B]`.
- A shuffled order stays put across frames until the next pulse or the next input change.
- Any change to the Loop input's value throws the shuffle away. A different value, an added or removed item, or a reorder upstream all send the output back to the input's own order. If the input changes on the same frame that Shuffle fires, the new input is shuffled straight away.
- Re-sending an identical loop usually does not count as a change. Some sources count every send as a change, for example a message received over a WebSocket, so a repeated identical message from them also resets the order.

Shuffle acts when it turns on, not while it stays on. It needs to be true and to have changed on that frame. A Boolean held at true shuffles once, when it switches on, and not again until it goes false and back to true.

The new order comes from a fresh random seed every time. It cannot be seeded or repeated. Two Loop Shuffle patches given the same input and pulse draw their orders independently, so the orders may or may not match. Every arrangement is possible, including the one you already had. A shuffle can therefore leave items where they were, and a two-item loop keeps its order about half the time.

Empty and single-item loops pass through as they are. The Index output is then empty or `[0]`.

The Index output is always `0, 1, 2 … n−1` in output order. It numbers the positions of the shuffled loop. It does **not** report where each item sat in the original loop.

The first time the patch evaluates, the Loop input is treated as new, so the output starts in the input's order.

## Examples

- **Shuffle a card deck** - Feed a loop of card names in and fire Shuffle from an Interaction's Tap to deal them in a new order
- **Randomized quiz** - Shuffle a loop of question strings once when the screen appears so each run asks them in a different order
- **Photo grid remix** - Shuffle a loop of images driving a looped image layer so a tap rearranges the grid
- **Playlist shuffle** - Reorder a loop of track titles on a "shuffle" button press and keep that order until the list itself changes
- **Random color assignment** - Shuffle a palette loop so each looped layer picks up a different, non-repeating color on each tap
- **Reshuffle on demand** - Wire a repeating pulse into Shuffle to keep remixing an already shuffled order, for example for a "spin" animation
- **Unique random picks** - Shuffle a loop of options and take the first few items for random choices with no item picked twice

## Notes

- **Not seeded**: each shuffle draws a new random seed, so results cannot be reproduced between runs, and two patches shuffle independently of each other.
- **Index output is positional**: it numbers output positions only. To track where items came from, shuffle a loop of the original indices (`0…n−1`), then use Loop Select to pick items from the original loop by those shuffled indices.
- **Related patches**: Loop Reverse reverses order. Loop Dedupe removes repeated values. Loop Select picks items by index. Loop Builder assembles the loop to shuffle. Random produces single random numbers.

## JavaScript

```javascript
// One Loop Shuffle instance: remembers its last output between frames.
class LoopShuffle {
  constructor() { this.output = []; this.lastInput = undefined; this.lastPulse = false; }

  evaluate(loop, shufflePulse) {
    const inputChanged = !deepEqual(loop, this.lastInput);
    const pulseChanged = shufflePulse !== this.lastPulse;
    this.lastInput = loop; this.lastPulse = shufflePulse;

    // Start from the fresh input if it changed, otherwise keep mutating our own output.
    let next = inputChanged ? [...loop] : [...this.output];

    if (shufflePulse && pulseChanged) {
      for (let i = next.length - 1; i > 0; i--) {   // uniform random permutation
        const j = Math.floor(Math.random() * (i + 1));
        [next[i], next[j]] = [next[j], next[i]];
      }
    }

    this.output = next;
    return { loop: next, index: next.map((_, i) => i) }; // index = output positions, not origins
  }
}
const deepEqual = (a, b) => JSON.stringify(a) === JSON.stringify(b);
```

## Swift

```swift
import SwiftUI

struct ShuffledGrid: View {
    let source: [Color]                  // the Loop input
    @State private var order: [Color] = []

    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(), count: 4)) {
            ForEach(Array(order.enumerated()), id: \.offset) { index, color in   // index = Index output
                color.frame(height: 60)
            }
        }
        .onAppear { order = source }
        .onChange(of: source) { order = $0 }        // input change resets to input order
        .onTapGesture { order.shuffle() }           // Shuffle pulse reshuffles the current order
    }
}
```

## Sample

```json
{
  "identifier": 8396386838659511174,
  "builtin": "LOOP_SHUFFLE",
  "prototype": "builtin.loop.mutations.shuffle",
  "layerHierarchy": {
    "identifier": 0
  },
  "name": "Loop Shuffle",
  "inputs": [
    {
      "identifier": 0,
      "tag": 100,
      "name": "Loop",
      "typeInfo": {"type": "FLOAT", "subtype": 0},
      "defaultValue": {},
      "editorData": {
        "type": "MAP",
        "mapVal": [
          {"key": "isVariant", "value": {"type": "BOOLEAN", "boolVal": true}}
        ]
      },
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 200,
      "name": "Value",
      "typeInfo": {"type": "FLOAT", "subtype": 0},
      "defaultValue": {},
      "editorData": {
        "type": "MAP",
        "mapVal": [
          {"key": "hidden", "value": {"type": "BOOLEAN", "boolVal": true}}
        ]
      },
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 300,
      "name": "Index",
      "typeInfo": {"type": "INTEGER", "subtype": 0},
      "defaultValue": {"type": "FLOAT", "floatVal": 0.0},
      "editorData": {
        "type": "MAP",
        "mapVal": [
          {"key": "hidden", "value": {"type": "BOOLEAN", "boolVal": true}}
        ]
      },
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 400,
      "name": "Shuffle",
      "typeInfo": {"type": "BOOLEAN", "subtype": 1},
      "defaultValue": {"type": "FLOAT", "floatVal": 0.0},
      "editorData": {"type": "MAP", "mapVal": []},
      "loopBehavior": "Default",
      "virtualPortID": 0
    }
  ],
  "outputs": [
    {
      "identifier": 0,
      "tag": 1000,
      "name": "Loop",
      "typeInfo": {"type": "FLOAT", "subtype": 0},
      "defaultValue": {},
      "editorData": {"type": "MAP", "mapVal": []},
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 2000,
      "name": "Index",
      "typeInfo": {"type": "INTEGER", "subtype": 1},
      "defaultValue": {"type": "FLOAT", "floatVal": 0.0},
      "editorData": {"type": "MAP", "mapVal": []},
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
            {"key": "category", "value": {"type": "STRING", "strVal": "Loops"}}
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
  "title": "builtin.loop.mutations.shuffle instance",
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
      "const": "LOOP_SHUFFLE"
    },
    "prototype": {
      "const": "builtin.loop.mutations.shuffle"
    },
    "name": {
      "type": "string",
      "default": "Loop Shuffle"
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
                    "strVal": "Loops"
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
            "tag"
          ],
          "properties": {
            "name": {
              "const": "Loop",
              "description": "The loop to shuffle. Any change to its value resets the output to this order"
            },
            "tag": {
              "const": 100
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
              "const": "Value",
              "description": "Hidden and ignored. Shared with other loop-editing patches, not used by Shuffle"
            },
            "tag": {
              "const": 200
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
              "const": "Index",
              "description": "Hidden and ignored. Shared with other loop-editing patches, not used by Shuffle"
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
              "const": 300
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
              "const": "Shuffle",
              "description": "Randomly reorders the current output loop each time it fires"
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
              "const": 400
            }
          }
        }
      ],
      "minItems": 4
    },
    "outputs": {
      "type": "array",
      "prefixItems": [
        {
          "type": "object",
          "required": [
            "name",
            "tag"
          ],
          "properties": {
            "name": {
              "const": "Loop",
              "description": "The items in their current order: shuffled, or as they came in"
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
              "const": "Index",
              "description": "0, 1, 2 \u2026 one per output item, counting positions in output order"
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
                  "const": 1
                }
              }
            },
            "tag": {
              "const": 2000
            }
          }
        }
      ],
      "minItems": 2
    }
  },
  "oneOf": [
    {
      "title": "Number",
      "properties": {
        "inputs": {
          "prefixItems": [
            {
              "required": [],
              "properties": {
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
                }
              }
            },
            {
              "required": [],
              "properties": {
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
                }
              }
            }
          ]
        },
        "outputs": {
          "prefixItems": [
            {
              "required": [],
              "properties": {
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
                }
              }
            }
          ]
        }
      }
    },
    {
      "title": "VEC2",
      "deprecated": true,
      "properties": {
        "inputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
                "typeInfo": {
                  "type": "object",
                  "required": [
                    "type"
                  ],
                  "properties": {
                    "type": {
                      "const": "VEC2"
                    },
                    "subtype": {
                      "const": 0
                    }
                  }
                }
              }
            },
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
                "typeInfo": {
                  "type": "object",
                  "required": [
                    "type"
                  ],
                  "properties": {
                    "type": {
                      "const": "VEC2"
                    },
                    "subtype": {
                      "const": 0
                    }
                  }
                }
              }
            }
          ]
        },
        "outputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
                "typeInfo": {
                  "type": "object",
                  "required": [
                    "type"
                  ],
                  "properties": {
                    "type": {
                      "const": "VEC2"
                    },
                    "subtype": {
                      "const": 0
                    }
                  }
                }
              }
            }
          ]
        }
      }
    },
    {
      "title": "Point 3D",
      "properties": {
        "inputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
                "typeInfo": {
                  "type": "object",
                  "required": [
                    "type"
                  ],
                  "properties": {
                    "type": {
                      "const": "VEC3"
                    },
                    "subtype": {
                      "const": 0
                    }
                  }
                }
              }
            },
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
                "typeInfo": {
                  "type": "object",
                  "required": [
                    "type"
                  ],
                  "properties": {
                    "type": {
                      "const": "VEC3"
                    },
                    "subtype": {
                      "const": 0
                    }
                  }
                }
              }
            }
          ]
        },
        "outputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
                "typeInfo": {
                  "type": "object",
                  "required": [
                    "type"
                  ],
                  "properties": {
                    "type": {
                      "const": "VEC3"
                    },
                    "subtype": {
                      "const": 0
                    }
                  }
                }
              }
            }
          ]
        }
      }
    },
    {
      "title": "Point 4D",
      "properties": {
        "inputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
                "typeInfo": {
                  "type": "object",
                  "required": [
                    "type"
                  ],
                  "properties": {
                    "type": {
                      "const": "VEC4"
                    },
                    "subtype": {
                      "const": 0
                    }
                  }
                }
              }
            },
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
                "typeInfo": {
                  "type": "object",
                  "required": [
                    "type"
                  ],
                  "properties": {
                    "type": {
                      "const": "VEC4"
                    },
                    "subtype": {
                      "const": 0
                    }
                  }
                }
              }
            }
          ]
        },
        "outputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
                "typeInfo": {
                  "type": "object",
                  "required": [
                    "type"
                  ],
                  "properties": {
                    "type": {
                      "const": "VEC4"
                    },
                    "subtype": {
                      "const": 0
                    }
                  }
                }
              }
            }
          ]
        }
      }
    },
    {
      "title": "Boolean",
      "properties": {
        "inputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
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
                }
              }
            },
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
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
                }
              }
            }
          ]
        },
        "outputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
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
                }
              }
            }
          ]
        }
      }
    },
    {
      "title": "Index",
      "properties": {
        "inputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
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
                }
              }
            },
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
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
                }
              }
            }
          ]
        },
        "outputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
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
                }
              }
            }
          ]
        }
      }
    },
    {
      "title": "Image",
      "properties": {
        "inputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
                "typeInfo": {
                  "type": "object",
                  "required": [
                    "type"
                  ],
                  "properties": {
                    "type": {
                      "const": "IMAGE"
                    },
                    "subtype": {
                      "const": 0
                    }
                  }
                }
              }
            },
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
                "typeInfo": {
                  "type": "object",
                  "required": [
                    "type"
                  ],
                  "properties": {
                    "type": {
                      "const": "IMAGE"
                    },
                    "subtype": {
                      "const": 0
                    }
                  }
                }
              }
            }
          ]
        },
        "outputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
                "typeInfo": {
                  "type": "object",
                  "required": [
                    "type"
                  ],
                  "properties": {
                    "type": {
                      "const": "IMAGE"
                    },
                    "subtype": {
                      "const": 0
                    }
                  }
                }
              }
            }
          ]
        }
      }
    },
    {
      "title": "Video",
      "properties": {
        "inputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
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
                }
              }
            },
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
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
                }
              }
            }
          ]
        },
        "outputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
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
                }
              }
            }
          ]
        }
      }
    },
    {
      "title": "Sound",
      "properties": {
        "inputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
                "typeInfo": {
                  "type": "object",
                  "required": [
                    "type"
                  ],
                  "properties": {
                    "type": {
                      "const": "SOUND"
                    },
                    "subtype": {
                      "const": 0
                    }
                  }
                }
              }
            },
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
                "typeInfo": {
                  "type": "object",
                  "required": [
                    "type"
                  ],
                  "properties": {
                    "type": {
                      "const": "SOUND"
                    },
                    "subtype": {
                      "const": 0
                    }
                  }
                }
              }
            }
          ]
        },
        "outputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
                "typeInfo": {
                  "type": "object",
                  "required": [
                    "type"
                  ],
                  "properties": {
                    "type": {
                      "const": "SOUND"
                    },
                    "subtype": {
                      "const": 0
                    }
                  }
                }
              }
            }
          ]
        }
      }
    },
    {
      "title": "Bezier",
      "properties": {
        "inputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
                "typeInfo": {
                  "type": "object",
                  "required": [
                    "type"
                  ],
                  "properties": {
                    "type": {
                      "const": "PATH"
                    },
                    "subtype": {
                      "const": 0
                    }
                  }
                }
              }
            },
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
                "typeInfo": {
                  "type": "object",
                  "required": [
                    "type"
                  ],
                  "properties": {
                    "type": {
                      "const": "PATH"
                    },
                    "subtype": {
                      "const": 0
                    }
                  }
                }
              }
            }
          ]
        },
        "outputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
                "typeInfo": {
                  "type": "object",
                  "required": [
                    "type"
                  ],
                  "properties": {
                    "type": {
                      "const": "PATH"
                    },
                    "subtype": {
                      "const": 0
                    }
                  }
                }
              }
            }
          ]
        }
      }
    },
    {
      "title": "Text",
      "properties": {
        "inputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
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
                }
              }
            },
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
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
                }
              }
            }
          ]
        },
        "outputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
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
                }
              }
            }
          ]
        }
      }
    },
    {
      "title": "JSON",
      "properties": {
        "inputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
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
                }
              }
            },
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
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
                }
              }
            }
          ]
        },
        "outputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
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
                }
              }
            }
          ]
        }
      }
    },
    {
      "title": "DATAFILE",
      "deprecated": true,
      "properties": {
        "inputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
                "typeInfo": {
                  "type": "object",
                  "required": [
                    "type"
                  ],
                  "properties": {
                    "type": {
                      "const": "DATAFILE"
                    },
                    "subtype": {
                      "const": 0
                    }
                  }
                }
              }
            },
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
                "typeInfo": {
                  "type": "object",
                  "required": [
                    "type"
                  ],
                  "properties": {
                    "type": {
                      "const": "DATAFILE"
                    },
                    "subtype": {
                      "const": 0
                    }
                  }
                }
              }
            }
          ]
        },
        "outputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
                "typeInfo": {
                  "type": "object",
                  "required": [
                    "type"
                  ],
                  "properties": {
                    "type": {
                      "const": "DATAFILE"
                    },
                    "subtype": {
                      "const": 0
                    }
                  }
                }
              }
            }
          ]
        }
      }
    },
    {
      "title": "SCRIPT",
      "deprecated": true,
      "properties": {
        "inputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
                "typeInfo": {
                  "type": "object",
                  "required": [
                    "type"
                  ],
                  "properties": {
                    "type": {
                      "const": "SCRIPT"
                    },
                    "subtype": {
                      "const": 0
                    }
                  }
                }
              }
            },
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
                "typeInfo": {
                  "type": "object",
                  "required": [
                    "type"
                  ],
                  "properties": {
                    "type": {
                      "const": "SCRIPT"
                    },
                    "subtype": {
                      "const": 0
                    }
                  }
                }
              }
            }
          ]
        },
        "outputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
                "typeInfo": {
                  "type": "object",
                  "required": [
                    "type"
                  ],
                  "properties": {
                    "type": {
                      "const": "SCRIPT"
                    },
                    "subtype": {
                      "const": 0
                    }
                  }
                }
              }
            }
          ]
        }
      }
    },
    {
      "title": "Size Axis",
      "properties": {
        "inputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
                "typeInfo": {
                  "type": "object",
                  "required": [
                    "type"
                  ],
                  "properties": {
                    "type": {
                      "const": "DIMENSION"
                    },
                    "subtype": {
                      "const": 0
                    }
                  }
                }
              }
            },
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
                "typeInfo": {
                  "type": "object",
                  "required": [
                    "type"
                  ],
                  "properties": {
                    "type": {
                      "const": "DIMENSION"
                    },
                    "subtype": {
                      "const": 0
                    }
                  }
                }
              }
            }
          ]
        },
        "outputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
                "typeInfo": {
                  "type": "object",
                  "required": [
                    "type"
                  ],
                  "properties": {
                    "type": {
                      "const": "DIMENSION"
                    },
                    "subtype": {
                      "const": 0
                    }
                  }
                }
              }
            }
          ]
        }
      }
    },
    {
      "title": "Size",
      "properties": {
        "inputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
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
                }
              }
            },
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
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
                }
              }
            }
          ]
        },
        "outputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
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
                }
              }
            }
          ]
        }
      }
    },
    {
      "title": "Space Axis",
      "properties": {
        "inputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
                "typeInfo": {
                  "type": "object",
                  "required": [
                    "type"
                  ],
                  "properties": {
                    "type": {
                      "const": "SPACING"
                    },
                    "subtype": {
                      "const": 0
                    }
                  }
                }
              }
            },
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
                "typeInfo": {
                  "type": "object",
                  "required": [
                    "type"
                  ],
                  "properties": {
                    "type": {
                      "const": "SPACING"
                    },
                    "subtype": {
                      "const": 0
                    }
                  }
                }
              }
            }
          ]
        },
        "outputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
                "typeInfo": {
                  "type": "object",
                  "required": [
                    "type"
                  ],
                  "properties": {
                    "type": {
                      "const": "SPACING"
                    },
                    "subtype": {
                      "const": 0
                    }
                  }
                }
              }
            }
          ]
        }
      }
    },
    {
      "title": "Spacing",
      "properties": {
        "inputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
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
                }
              }
            },
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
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
                }
              }
            }
          ]
        },
        "outputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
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
                }
              }
            }
          ]
        }
      }
    },
    {
      "title": "TEXT_ATTRIBUTES",
      "deprecated": true,
      "properties": {
        "inputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
                "typeInfo": {
                  "type": "object",
                  "required": [
                    "type"
                  ],
                  "properties": {
                    "type": {
                      "const": "TEXT_ATTRIBUTES"
                    },
                    "subtype": {
                      "const": 0
                    }
                  }
                }
              }
            },
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
                "typeInfo": {
                  "type": "object",
                  "required": [
                    "type"
                  ],
                  "properties": {
                    "type": {
                      "const": "TEXT_ATTRIBUTES"
                    },
                    "subtype": {
                      "const": 0
                    }
                  }
                }
              }
            }
          ]
        },
        "outputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
                "typeInfo": {
                  "type": "object",
                  "required": [
                    "type"
                  ],
                  "properties": {
                    "type": {
                      "const": "TEXT_ATTRIBUTES"
                    },
                    "subtype": {
                      "const": 0
                    }
                  }
                }
              }
            }
          ]
        }
      }
    },
    {
      "title": "Keyframes",
      "properties": {
        "inputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
                "typeInfo": {
                  "type": "object",
                  "required": [
                    "type"
                  ],
                  "properties": {
                    "type": {
                      "const": "KEYFRAMES"
                    },
                    "subtype": {
                      "const": 0
                    }
                  }
                }
              }
            },
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
                "typeInfo": {
                  "type": "object",
                  "required": [
                    "type"
                  ],
                  "properties": {
                    "type": {
                      "const": "KEYFRAMES"
                    },
                    "subtype": {
                      "const": 0
                    }
                  }
                }
              }
            }
          ]
        },
        "outputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
                "typeInfo": {
                  "type": "object",
                  "required": [
                    "type"
                  ],
                  "properties": {
                    "type": {
                      "const": "KEYFRAMES"
                    },
                    "subtype": {
                      "const": 0
                    }
                  }
                }
              }
            }
          ]
        }
      }
    },
    {
      "title": "Photo Library Asset",
      "properties": {
        "inputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
                "typeInfo": {
                  "type": "object",
                  "required": [
                    "type"
                  ],
                  "properties": {
                    "type": {
                      "const": "PHOTO_LIBRARY_ASSET"
                    },
                    "subtype": {
                      "const": 0
                    }
                  }
                }
              }
            },
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
                "typeInfo": {
                  "type": "object",
                  "required": [
                    "type"
                  ],
                  "properties": {
                    "type": {
                      "const": "PHOTO_LIBRARY_ASSET"
                    },
                    "subtype": {
                      "const": 0
                    }
                  }
                }
              }
            }
          ]
        },
        "outputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
                "typeInfo": {
                  "type": "object",
                  "required": [
                    "type"
                  ],
                  "properties": {
                    "type": {
                      "const": "PHOTO_LIBRARY_ASSET"
                    },
                    "subtype": {
                      "const": 0
                    }
                  }
                }
              }
            }
          ]
        }
      }
    },
    {
      "title": "Spark Effect",
      "properties": {
        "inputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
                "typeInfo": {
                  "type": "object",
                  "required": [
                    "type"
                  ],
                  "properties": {
                    "type": {
                      "const": "SPARK_EFFECT"
                    },
                    "subtype": {
                      "const": 0
                    }
                  }
                }
              }
            },
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
                "typeInfo": {
                  "type": "object",
                  "required": [
                    "type"
                  ],
                  "properties": {
                    "type": {
                      "const": "SPARK_EFFECT"
                    },
                    "subtype": {
                      "const": 0
                    }
                  }
                }
              }
            }
          ]
        },
        "outputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
                "typeInfo": {
                  "type": "object",
                  "required": [
                    "type"
                  ],
                  "properties": {
                    "type": {
                      "const": "SPARK_EFFECT"
                    },
                    "subtype": {
                      "const": 0
                    }
                  }
                }
              }
            }
          ]
        }
      }
    },
    {
      "title": "Layer Effects",
      "properties": {
        "inputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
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
                }
              }
            },
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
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
                }
              }
            }
          ]
        },
        "outputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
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
                }
              }
            }
          ]
        }
      }
    },
    {
      "title": "Lottie Animation",
      "properties": {
        "inputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
                "typeInfo": {
                  "type": "object",
                  "required": [
                    "type"
                  ],
                  "properties": {
                    "type": {
                      "const": "LOTTIE_ANIMATION"
                    },
                    "subtype": {
                      "const": 0
                    }
                  }
                }
              }
            },
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
                "typeInfo": {
                  "type": "object",
                  "required": [
                    "type"
                  ],
                  "properties": {
                    "type": {
                      "const": "LOTTIE_ANIMATION"
                    },
                    "subtype": {
                      "const": 0
                    }
                  }
                }
              }
            }
          ]
        },
        "outputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
                "typeInfo": {
                  "type": "object",
                  "required": [
                    "type"
                  ],
                  "properties": {
                    "type": {
                      "const": "LOTTIE_ANIMATION"
                    },
                    "subtype": {
                      "const": 0
                    }
                  }
                }
              }
            }
          ]
        }
      }
    },
    {
      "title": "3D Model",
      "properties": {
        "inputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
                "typeInfo": {
                  "type": "object",
                  "required": [
                    "type"
                  ],
                  "properties": {
                    "type": {
                      "const": "MODEL_3D"
                    },
                    "subtype": {
                      "const": 0
                    }
                  }
                }
              }
            },
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
                "typeInfo": {
                  "type": "object",
                  "required": [
                    "type"
                  ],
                  "properties": {
                    "type": {
                      "const": "MODEL_3D"
                    },
                    "subtype": {
                      "const": 0
                    }
                  }
                }
              }
            }
          ]
        },
        "outputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
                "typeInfo": {
                  "type": "object",
                  "required": [
                    "type"
                  ],
                  "properties": {
                    "type": {
                      "const": "MODEL_3D"
                    },
                    "subtype": {
                      "const": 0
                    }
                  }
                }
              }
            }
          ]
        }
      }
    },
    {
      "title": "Raw Data",
      "properties": {
        "inputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
                "typeInfo": {
                  "type": "object",
                  "required": [
                    "type"
                  ],
                  "properties": {
                    "type": {
                      "const": "RAW_DATA"
                    },
                    "subtype": {
                      "const": 0
                    }
                  }
                }
              }
            },
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
                "typeInfo": {
                  "type": "object",
                  "required": [
                    "type"
                  ],
                  "properties": {
                    "type": {
                      "const": "RAW_DATA"
                    },
                    "subtype": {
                      "const": 0
                    }
                  }
                }
              }
            }
          ]
        },
        "outputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
                "typeInfo": {
                  "type": "object",
                  "required": [
                    "type"
                  ],
                  "properties": {
                    "type": {
                      "const": "RAW_DATA"
                    },
                    "subtype": {
                      "const": 0
                    }
                  }
                }
              }
            }
          ]
        }
      }
    },
    {
      "title": "Color",
      "properties": {
        "inputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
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
                }
              }
            },
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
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
                }
              }
            }
          ]
        },
        "outputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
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
                }
              }
            }
          ]
        }
      }
    },
    {
      "title": "Progress",
      "properties": {
        "inputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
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
                }
              }
            },
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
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
                }
              }
            }
          ]
        },
        "outputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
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
                }
              }
            }
          ]
        }
      }
    },
    {
      "title": "Position",
      "properties": {
        "inputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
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
                }
              }
            },
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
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
                }
              }
            }
          ]
        },
        "outputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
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
                }
              }
            }
          ]
        }
      }
    },
    {
      "title": "VEC2 Size",
      "deprecated": true,
      "properties": {
        "inputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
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
                }
              }
            },
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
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
                }
              }
            }
          ]
        },
        "outputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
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
                }
              }
            }
          ]
        }
      }
    },
    {
      "title": "Anchor",
      "properties": {
        "inputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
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
                }
              }
            },
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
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
                }
              }
            }
          ]
        },
        "outputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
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
                }
              }
            }
          ]
        }
      }
    },
    {
      "title": "VEC2 MapCenter",
      "deprecated": true,
      "properties": {
        "inputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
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
                }
              }
            },
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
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
                }
              }
            }
          ]
        },
        "outputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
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
                }
              }
            }
          ]
        }
      }
    },
    {
      "title": "VEC2 MapSpan",
      "deprecated": true,
      "properties": {
        "inputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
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
                }
              }
            },
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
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
                }
              }
            }
          ]
        },
        "outputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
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
                }
              }
            }
          ]
        }
      }
    },
    {
      "title": "Edges",
      "properties": {
        "inputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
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
                }
              }
            },
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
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
                }
              }
            }
          ]
        },
        "outputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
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
                }
              }
            }
          ]
        }
      }
    },
    {
      "title": "Corner Radius",
      "properties": {
        "inputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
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
                }
              }
            },
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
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
                }
              }
            }
          ]
        },
        "outputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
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
                }
              }
            }
          ]
        }
      }
    },
    {
      "title": "Pulse",
      "properties": {
        "inputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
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
                }
              }
            },
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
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
                }
              }
            }
          ]
        },
        "outputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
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
                }
              }
            }
          ]
        }
      }
    },
    {
      "title": "Layer",
      "properties": {
        "inputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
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
                      "const": 1
                    }
                  }
                }
              }
            },
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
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
                      "const": 1
                    }
                  }
                }
              }
            }
          ]
        },
        "outputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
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
                      "const": 1
                    }
                  }
                }
              }
            }
          ]
        }
      }
    },
    {
      "title": "Connection",
      "properties": {
        "inputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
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
                }
              }
            },
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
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
                }
              }
            }
          ]
        },
        "outputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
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
                }
              }
            }
          ]
        }
      }
    },
    {
      "title": "Color (solid only)",
      "properties": {
        "inputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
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
                }
              }
            },
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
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
                }
              }
            }
          ]
        },
        "outputs": {
          "prefixItems": [
            {
              "required": [
                "typeInfo"
              ],
              "properties": {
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
                }
              }
            }
          ]
        }
      }
    }
  ],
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
