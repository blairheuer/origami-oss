---
name: Pop Animation
prototype: builtin.bouncy
category: Animation
layer: false
container: false
stateful: true
deviceFunction: false
component: false
variableType: true
keywords: [pop, spring, bouncy, bounce, physics, animate, ease, overshoot, damping, tension, friction, smooth, follow, chase, wobble, elastic]
aliases: ["Bouncy", "Spring", "Animation"]
shortcut: ⌥A
libraryTags: ["important"]
availableInComponentsOnly: false
---

## Short Description

Spring a value toward a target with natural, bouncy physics.

## Pseudocode

```
popAnimation(target, bounciness, speed) -> springValue  // mass-1 spring chasing target each frame; jumps to target on first frame, snaps when settled
```

## Description

Pop Animation smoothly animates its output toward the Number input using spring physics, so every change in Number becomes a natural, momentum-carrying motion. Bounciness controls how much it overshoots and wobbles, and Speed controls how quickly it gets there. It works with numbers, points (2D, 3D, 4D), position, anchor, edges, corner radius, sizes, spacing and colors, each component springing independently.

## Ports

### Inputs

| Name       | Type     | typeInfo       | Default       | Loop           | Category | Description                                                                 | Tag |
|------------|----------|----------------|---------------|----------------|----------|-----------------------------------------------------------------------------|-----|
| Number     | variable | `<T>` variable | `<T> default` | Loop the Patch |          | Target value; the output springs toward it whenever it changes              | 1   |
| Bounciness | Number   | `FLOAT`        | 5             | Loop the Patch |          | How much the motion overshoots and wobbles before settling; peaks near 42.5 | 10  |
| Speed      | Number   | `FLOAT`        | 10            | Loop the Patch |          | How stiff the spring is; higher reaches the target faster                   | 11  |

### Outputs

| Name     | Type     | typeInfo       | Default | Category | Description                                                  | Tag |
|----------|----------|----------------|---------|----------|--------------------------------------------------------------|-----|
| Progress | variable | `<T>` variable |         |          | The animated value, moving from where it was toward Number   | 100 |

### Variable types available

| Type | typeInfo |
|------|----------|
| Anchor | `VEC2` subtype 5 |
| Color | `COLOR` subtype 0 |
| Corner Radius | `VEC4` subtype 13 |
| Edges | `VEC4` subtype 12 |
| Number | `FLOAT` subtype 0 |
| Point 3D | `VEC3` subtype 0 |
| Point 4D | `VEC4` subtype 0 |
| Position | `VEC2` subtype 1 |
| Progress | `FLOAT` subtype 6 |
| Size | `DIMENSION_VEC2` subtype 0 |
| Size Axis | `DIMENSION` subtype 0 |
| Space Axis | `SPACING` subtype 0 |
| Spacing | `SPACING_VEC2` subtype 0 |

## Port Notes

<!-- schema-trait: is_float -->

**Variable-type**: Number and the output Progress always share one type, picked as the patch's type. The output carries the animated value of that type, not a 0–1 progress, despite its name. Bounciness and Speed always stay plain numbers, whatever type is picked.

**Designer-selectable types**: Number, Progress, Position, Anchor, Point 3D, Point 4D, Corner Radius, Edges, Size Axis, Size, Space Axis, Spacing and Color. Multi-component types spring every component at once with the same Bounciness and Speed.

**Speed and Bounciness are one spring**: the two numbers are converted together into a spring's stiffness and damping. Speed mostly sets stiffness. Bounciness then shifts the damping, from close to no overshoot at 0 up to very bouncy near 42.5. The same conversion is exposed on its own by the Bouncy Converter patch, which outputs the resulting Friction and Tension.

**Loops**: every input is read per loop item, and each item keeps its own spring (position and velocity). A loop of 5 targets gives 5 independent animations, and the output has as many items as the longest input.

## How It Works

**First frame jumps, later changes animate.** The first time the patch evaluates, and for any loop item that has just been added, the output is set straight to Number with zero velocity. There is no animation from 0. After that, whenever Number changes, the output springs from its current value and velocity toward the new target. Changing the target mid-flight keeps the existing momentum. If the loop gets shorter, the extra items' springs are discarded. If it grows again, the new items start fresh and jump straight to their target.

**Spring physics.** On each frame the patch advances a spring with mass 1, in 8 small steps across the frame's elapsed time. The pull toward the target is proportional to the remaining distance, and damping is proportional to velocity. Elapsed time is wall-clock time between frames, so the motion runs at the same speed at any frame rate. While the preview is paused the elapsed time is 0. When the Viewer's slow-animations setting is on, elapsed time is divided by 10, so the animation runs 10× slower.

**Settling and snapping.** The animation counts as finished once velocity is below 0.0001 and the value is within 0.000001 of the target, on every component. At that point the output snaps exactly to the target, so downstream values are never left slightly off. While any loop item is still moving, the patch asks to run again on the next frame. Once all items have settled it stops until an input changes.

**Exact pass-through when settled.** Whenever the animated value matches the target within that tolerance, the patch outputs the Number input itself, not a recomputed copy. This preserves anything about the input that the spring math doesn't carry (see Color and Size below).

**What the numbers mean (worked from the conversion, mass 1):**
- Defaults (Bounciness 5, Speed 10): a stiff spring that overshoots by about 2% before settling.
- Bounciness 0, Speed 10: nearly critically damped, with essentially no overshoot.
- Bounciness 42.5: the bounciest setting, with very light damping and a long wobble.
- Bounciness above 42.5 gets *less* bouncy again: 85 behaves like 0, and higher values are more sluggish than 0. Negative Bounciness is also more damped than 0.
- Speed 0 does not stop the animation. It still moves, slowly and with more bounce.

**No clamping.** Neither Bounciness nor Speed is limited. Negative Speed weakens the spring until the motion stops settling: at the default Bounciness, Speed below about −0.5 turns the damping negative and the motion grows instead of settling.

**Color.** Colors are animated as their four RGBA components. A gradient is animated using only its first color. Each in-between frame outputs a solid color, and the original gradient comes back once the animation settles (the exact pass-through above). Components are not clamped, so a bouncy color animation can overshoot past 0 or 1 in between.

**Size and spacing.** Size Axis, Size, Space Axis and Spacing animate their numeric amount. A percentage stays a percentage while moving. Auto and Grow sizes, and non-fixed spacing, count as 0 during the motion. For example, a 100-point width springing to Auto shrinks toward 0 and then becomes Auto once it settles.

## Examples

- **Tap to scale** - Feed a Switch through an Option Picker (1 or 1.1) into Number and wire the output to a layer's Scale, so a button pops up on tap
- **Card drag release** - Set the patch type to Position and drive Number with a snap point chosen when a drag ends, so the card springs into place with momentum
- **Bouncy menu reveal** - Spring a panel's Y position between hidden and shown with Bounciness around 15 for a playful overshoot
- **Smooth follower** - Feed a raw, jumpy value (such as a scroll offset or sensor reading) into Number with Bounciness 0 to get a smooth, lag-behind follower without overshoot
- **Color pulse** - Set the type to Color and switch Number between two colors to spring smoothly between them
- **Staggered list** - Use a loop of targets so each list item gets its own independent spring
- **Size change** - Set the type to Size and spring a layer's width and height when it expands

## Notes

- Spring Animation is a separate spring patch. Classic Animation is the time-based (duration and curve) alternative. Bouncy Converter turns the same Bounciness and Speed pair into Friction and Tension values.
- A newly placed patch shows its target immediately. Only later changes animate, so a value that is already correct at the start of the preview will not bounce in.
- Above 42.5, raising Bounciness makes the motion less bouncy, which may be unexpected.

## JavaScript

```javascript
// Pop Animation: one spring per loop item, advanced once per frame.
function springParams(speed, bounciness) {
  const b = (bounciness / 1.7 / 20) * 0.8;          // normalized bounciness
  const s = speed / 1.7 / 20;                        // normalized speed
  const qcTension = 0.5 + s * (200 - 0.5);
  const noBounce =
    qcTension <= 18 ? 0.0007 * qcTension ** 3 - 0.031 * qcTension ** 2 + 0.64 * qcTension + 1.28
    : qcTension <= 44 ? 0.000044 * qcTension ** 3 - 0.006 * qcTension ** 2 + 0.36 * qcTension + 2
    : 0.00000045 * qcTension ** 3 - 0.000332 * qcTension ** 2 + 0.1078 * qcTension + 5.84;
  const t = 2 * b - b * b;                           // quadratic ease-out; peaks at b = 1
  const qcFriction = t * 0.01 + (1 - t) * noBounce;
  return {
    tension: 194 + ((qcTension - 30) / 50) * (375 - 194),
    friction: 25 + ((qcFriction - 8) / 2) * (25 - 19),
  };
}

function step(state, target, bounciness, speed, dt) {
  if (!state.existed) {                              // first frame: jump, no animation
    Object.assign(state, { existed: true, value: target, velocity: 0 });
    return { output: target, settled: true };
  }
  const { tension, friction } = springParams(speed, bounciness);
  let { value, velocity } = state;
  for (let i = 0; i < 8; i++) {                      // 8 sub-steps, mass 1
    const accel = tension * (target - value) - friction * velocity;
    value += (dt / 8) * velocity;
    velocity += accel * (dt / 8);
  }
  const settled = Math.abs(velocity) < 1e-4 && Math.abs(target - value) < 1e-6;
  if (settled) value = target;                       // snap
  state.value = value;
  state.velocity = velocity;
  return { output: value, settled };                 // keep running next frame while !settled
}
```

## Swift

```swift
// SwiftUI: a spring animation whose stiffness/damping come from Speed and Bounciness.
// Pop Animation's mapping yields, at the defaults (Speed 10, Bounciness 5),
// roughly stiffness ≈ 300 and damping ≈ 27 for mass 1.
struct PopButton: View {
    @State private var pressed = false

    var body: some View {
        Circle()
            .frame(width: 80, height: 80)
            .scaleEffect(pressed ? 1.1 : 1.0)               // Number: the target
            .animation(.interpolatingSpring(mass: 1,
                                            stiffness: 300,  // from Speed
                                            damping: 27),    // from Bounciness
                       value: pressed)
            .onTapGesture { pressed.toggle() }               // a new target keeps current velocity
    }
}
```

## Sample

```json
{
  "identifier": 7639680481351470389,
  "builtin": "BOUNCY",
  "prototype": "builtin.bouncy",
  "layerHierarchy": {
    "identifier": 0
  },
  "name": "Pop Animation",
  "inputs": [
    {
      "identifier": 0,
      "tag": 1,
      "name": "Number",
      "typeInfo": {
        "type": "FLOAT",
        "subtype": 0
      },
      "defaultValue": {},
      "editorData": {
        "type": "MAP",
        "mapVal": [
          {
            "key": "isVariant",
            "value": {
              "type": "BOOLEAN",
              "boolVal": true
            }
          }
        ]
      },
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 10,
      "name": "Bounciness",
      "typeInfo": {
        "type": "FLOAT",
        "subtype": 0
      },
      "defaultValue": {
        "type": "FLOAT",
        "floatVal": 5.0
      },
      "editorData": {
        "type": "MAP",
        "mapVal": []
      },
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 11,
      "name": "Speed",
      "typeInfo": {
        "type": "FLOAT",
        "subtype": 0
      },
      "defaultValue": {
        "type": "FLOAT",
        "floatVal": 10.0
      },
      "editorData": {
        "type": "MAP",
        "mapVal": []
      },
      "loopBehavior": "Default",
      "virtualPortID": 0
    }
  ],
  "outputs": [
    {
      "identifier": 0,
      "tag": 100,
      "name": "Progress",
      "typeInfo": {
        "type": "FLOAT",
        "subtype": 0
      },
      "defaultValue": {},
      "editorData": {
        "type": "MAP",
        "mapVal": [
          {
            "key": "isVariant",
            "value": {
              "type": "BOOLEAN",
              "boolVal": true
            }
          }
        ]
      },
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
            {
              "key": "aliases",
              "value": {
                "type": "ARRAY",
                "arrayVal": {
                  "value": [
                    {
                      "type": "STRING",
                      "strVal": "Bouncy"
                    },
                    {
                      "type": "STRING",
                      "strVal": "Spring"
                    },
                    {
                      "type": "STRING",
                      "strVal": "Animation"
                    }
                  ]
                }
              }
            },
            {
              "key": "category",
              "value": {
                "type": "STRING",
                "strVal": "Animation"
              }
            },
            {
              "key": "hotkeys",
              "value": {
                "type": "ARRAY",
                "arrayVal": {
                  "value": [
                    {
                      "type": "STRING",
                      "strVal": "⌥A"
                    }
                  ]
                }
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
                      "strVal": "important"
                    }
                  ]
                }
              }
            }
          ]
        }
      }
    ]
  },
  "kind": "BUILTIN_INSTANCE",
  "componentReference": {
    "mainUUID": {},
    "sourceUUID": {},
    "versionUUID": {}
  }
}
```

## Schema

```json
{
  "$schema": "https://json-schema.org/draft/2020-12/schema",
  "title": "builtin.bouncy instance",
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
      "const": "BOUNCY"
    },
    "prototype": {
      "const": "builtin.bouncy"
    },
    "name": {
      "type": "string",
      "default": "Pop Animation"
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
                  "key": "aliases",
                  "value": {
                    "type": "ARRAY",
                    "arrayVal": {
                      "value": [
                        {
                          "type": "STRING",
                          "strVal": "Bouncy"
                        },
                        {
                          "type": "STRING",
                          "strVal": "Spring"
                        },
                        {
                          "type": "STRING",
                          "strVal": "Animation"
                        }
                      ]
                    }
                  }
                },
                {
                  "key": "category",
                  "value": {
                    "type": "STRING",
                    "strVal": "Animation"
                  }
                },
                {
                  "key": "hotkeys",
                  "value": {
                    "type": "ARRAY",
                    "arrayVal": {
                      "value": [
                        {
                          "type": "STRING",
                          "strVal": "\u2325A"
                        }
                      ]
                    }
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
                          "strVal": "important"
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
            "tag"
          ],
          "properties": {
            "name": {
              "const": "Number",
              "description": "Target value; the output springs toward it whenever it changes"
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
            "tag"
          ],
          "properties": {
            "name": {
              "const": "Bounciness",
              "description": "How much the motion overshoots and wobbles before settling; peaks near 42.5"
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
              "const": 10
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
              "const": "Speed",
              "description": "How stiff the spring is; higher reaches the target faster"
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
              "const": 11
            }
          }
        }
      ],
      "minItems": 3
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
              "const": "Progress",
              "description": "The animated value, moving from where it was toward Number"
            },
            "tag": {
              "const": 100
            }
          }
        }
      ],
      "minItems": 1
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
