---
name: Loop Remove
prototype: builtin.loop.mutations.delete
category: Loops
layer: false
container: false
stateful: true
deviceFunction: false
component: false
variableType: true
keywords: [loop, remove, delete, erase, remove at index, splice, drop item, list, array, collection, edit loop]
aliases: []
shortcut: null
libraryTags: []
availableInComponentsOnly: false
---

## Short Description

Remove the item at a chosen position from a loop each time you pulse.

## Pseudocode

```
loopRemove(loop, index, remove) -> out  // on a Remove pulse, out = out without out[index]; resets to loop whenever loop changes
```

## Description

Loop Remove takes out the item at Index each time Remove is pulsed, and outputs the shortened loop along with its indices. It keeps its result between pulses, so repeated pulses keep shrinking the same loop. Any change to the incoming loop resets it. It works with loops of any type, and negative indices count back from the end.

## Ports

### Inputs

| Name   | Type     | typeInfo                    | Default       | Loop            | Category | Description                                                                          | Tag |
|--------|----------|-----------------------------|---------------|-----------------|----------|--------------------------------------------------------------------------------------|-----|
| Loop   | variable | `<T>` variable              | `<T> default` | Pass into Patch |          | The loop to remove items from. Any change here resets the output to this loop        | 100 |
| Value  | variable | `<T>` variable              | `<T> default` | Pass into Patch |          | Hidden in the editor and not used by this patch                                      | 200 |
| Index  | Index    | `INTEGER`                   | 0             | Pass into Patch |          | Position of the item to remove, counted from 0. Negative values count from the end   | 300 |
| Remove | Pulse    | `BOOLEAN` subtype 1 (Pulse) | false         | Pass into Patch |          | Removes the item at Index from the current output on the frame this turns on         | 400 |

### Outputs

| Name  | Type       | typeInfo                         | Default | Category | Description                                                 | Tag  |
|-------|------------|----------------------------------|---------|----------|-------------------------------------------------------------|------|
| Loop  | variable   | `<T>` variable                   |         |          | The loop with every removal so far applied                  | 1000 |
| Index | Loop Index | `INTEGER` subtype 1 (Loop Index) |         |          | The positions 0, 1, 2 … of the output Loop, one per item    | 2000 |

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

<!-- schema-trait: is_any_type -->

**Variable-type**: the Loop input, the hidden Value input and the Loop output all share one type, set by the patch's type choice. The type follows the Loop input. Index, Remove and the Index output always keep their fixed types. The patch copies the incoming items without converting them, so they come out with the type they arrived with.

**Whole-loop inputs**: the patch is one operation on one loop. It does not loop per item. Loop is read as a whole. Index and Remove are read only at their first item, so if a loop is connected to either one, only the first item's value is used. For Remove, though, the trigger is a change anywhere in the Remove input: if a loop drives Remove and its first item stays on while any other item changes, that counts as a new pulse. One Remove pulse removes at most one item.

**Value**: this port belongs to the shared design of the loop-editing patches, where other patches use it for the item to insert or replace. Here it is hidden and nothing reads it.

**Index output**: always has the same length as the Loop output and counts 0 to length − 1, so it shrinks by one with each successful removal.

## How It Works

The patch keeps its own result and keeps editing it. Each Remove pulse removes one item from the loop as it currently stands. That is the result of earlier removals, not the original input. With a Loop input of [a, b, c, d, e] and Index 1, the first pulse gives [a, c, d, e], the second gives [a, d, e], and the third gives [a, e]. Index always refers to positions in the current, already-shortened loop.

Any change to the Loop input throws away all earlier removals. On the frame the incoming loop changes, the output resets to the new incoming loop. If Remove fires on that same frame, the removal applies to the new loop. So if the upstream loop changes for any reason, for example a Loop Builder input is edited, every item removed so far comes back. A removal lasts only while the incoming loop stays unchanged.

Remove acts once, on the frame it turns on. Holding it on does nothing more while the Remove input stays unchanged, and turning it off does nothing. To remove again, turn it off and on, or send another pulse. Changing Index alone never removes anything. It only takes effect on the next pulse. Until the first removal, the Loop output matches the incoming loop.

Index edge cases, for a 5-item loop:
- 0 to 4 remove that item.
- 5 or more removes nothing. The loop passes through unchanged and no error is reported.
- −1 removes the last item, −2 the second-to-last, and so on down to −4, which removes item 1.
- −5, and any other exact negative multiple of the length (−10, −15 …), removes nothing.
- −6 wraps around to the last item again, −7 to the second-to-last, and so on.
- Fractional values are cut toward zero (2.7 acts as 2; −0.5 acts as 0).

Pulsing Remove on an empty loop does nothing. Both outputs stay empty.

## Examples

- **Dismiss a card** - Pulse Remove from an Interaction tap with Index set to the tapped card's position, so the card's data leaves the stack
- **Delete from a to-do list** - Keep a loop of task names and remove the one whose delete button was tapped
- **Remove the oldest item** - Index 0 drops the first item on each pulse, for a queue of notifications that clears from the front
- **Remove the newest item** - Index −1 removes the last item, like an undo for the latest entry
- **Hand of cards** - Remove a played card from a loop of card images, then feed the result to the layers that draw the hand
- **Shrinking selection grid** - Remove photos from a loop of images one at a time and use the Index output to lay out the rest

## Notes

- Removals last only while the incoming Loop stays the same. To keep a list across upstream changes, make sure nothing upstream changes the loop after the first removal.
- To always remove the last item, use Loop Remove Last, which has no Index. To swap an item for new values, use Loop Replace. To keep items by a condition rather than by position, use Loop Filter.
- An out-of-range Index fails silently: nothing is removed and the loop passes through unchanged. Check it against Loop Count if that matters.

## JavaScript

```javascript
class LoopRemove {
  constructor() { this.out = []; }

  // loopChanged: the incoming loop differs from last frame
  // removeTurnedOn: remove[0] is true and the Remove input changed this frame
  evaluate(loop, index, loopChanged, removeTurnedOn) {
    let next = loopChanged ? [...loop] : this.out;   // reset, or keep editing
    if (removeTurnedOn) {
      let i = Math.trunc(index[0]);
      if (i < 0 && next.length) i = (i % next.length) + next.length; // -1 → last
      if (i >= 0 && i < next.length) next = next.toSpliced(i, 1);    // else no-op
    }
    this.out = next;
    return { loop: next, index: next.map((_, k) => k) };
  }
}
```

## Swift

```swift
// SwiftUI: @State keeps the list between taps, like the patch's held output.
struct CardStack: View {
    let source: [String]
    @State private var items: [String] = []

    var body: some View {
        List {
            ForEach(Array(items.enumerated()), id: \.offset) { index, item in   // Index output
                Text(item)
                    .onTapGesture { remove(at: index) }                         // Remove pulse
            }
        }
        .onAppear { items = source }
        .onChange(of: source) { _, newValue in items = newValue }   // any change resets
    }

    private func remove(at index: Int) {
        var i = index
        if i < 0, !items.isEmpty { i = i % items.count + items.count }   // -1 → last
        guard items.indices.contains(i) else { return }                  // out of range: no-op
        items.remove(at: i)
    }
}
```

## Sample

```json
{
  "identifier": 7680684640490333302,
  "builtin": "LOOP_DELETE",
  "prototype": "builtin.loop.mutations.delete",
  "layerHierarchy": {
    "identifier": 0
  },
  "name": "Loop Remove",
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
      "editorData": {"type": "MAP", "mapVal": []},
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 400,
      "name": "Remove",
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
  "title": "builtin.loop.mutations.delete instance",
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
      "const": "LOOP_DELETE"
    },
    "prototype": {
      "const": "builtin.loop.mutations.delete"
    },
    "name": {
      "type": "string",
      "default": "Loop Remove"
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
              "description": "The loop to remove items from. Any change here resets the output to this loop"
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
              "description": "Hidden in the editor and not used by this patch"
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
              "description": "Position of the item to remove, counted from 0. Negative values count from the end"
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
              "const": "Remove",
              "description": "Removes the item at Index from the current output on the frame this turns on"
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
              "description": "The loop with every removal so far applied"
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
              "description": "The positions 0, 1, 2 \u2026 of the output Loop, one per item"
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
