---
name: ×
prototype: builtin.math.mul
category: Math
layer: false
container: false
stateful: false
deviceFunction: false
component: false
variableType: true
keywords: [multiply, times, product, scale, factor, multiplier, gain, amplify, component-wise, element-wise, negate, unit conversion]
aliases: ["Multiply", "Times", "*", "x", "Math"]
shortcut: ⌥8
libraryTags: []
availableInComponentsOnly: false
---

## Short Description

Multiply two or more values: numbers, points, sizes or colors, one component at a time.

## Pseudocode

```
multiply(a, b, c, ...) -> ((a * b) * c) * ...   // per component for points, sizes and colors; non-finite steps become 0
```

## Description

The × patch multiplies two to 100 inputs together in order and outputs the product. It works with numbers, whole numbers, points, sizes, spacing, edges, corner radii and solid colors. Multi-component values multiply each component separately. Use it to scale a value, convert units, or reverse a direction.

## Ports

### Inputs

| Name | Type     | typeInfo       | Default       | Loop           | Category | Description                                                    | Tag |
|------|----------|----------------|---------------|----------------|----------|----------------------------------------------------------------|-----|
|      | variable | `<T>` variable | `<T> default` | Loop the Patch |          | First factor; the running product starts here                  |     |
|      | variable | `<T>` variable | `<T> default` | Loop the Patch |          | Second factor; each added input multiplies the product further |     |

### Outputs

| Name | Type     | typeInfo       | Default | Category | Description                                       | Tag |
|------|----------|----------------|---------|----------|---------------------------------------------------|-----|
|      | variable | `<T>` variable |         |          | Product of all inputs, multiplied in input order  | 1   |

Its right-click menu offers 2 to 100 inputs.

### Variable types available

| Type | typeInfo |
|------|----------|
| Anchor | `VEC2` subtype 5 |
| Color (solid only) | `COLOR` subtype 1 |
| Corner Radius | `VEC4` subtype 13 |
| Edges | `VEC4` subtype 12 |
| Index | `INTEGER` subtype 0 |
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

**Variable-type**: Every input and the output follow one type choice on the patch, made from the right-click Type menu. The editor reads the patch's current type from its last input. No port has a fixed type.

<!-- schema-trait: is_ifv -->

**Subtypes share one calculation**: Number and Progress multiply the same way. So do Position, Anchor and the generic 2D vector, and so do Point 4D, Edges and Corner Radius. The subtype only changes how the editor presents the value.

**Output subtype**: The patch definition gives the output the selected type but not its subtype. A Position-typed × has Position inputs, but its output is defined as a plain 2D vector.

**Input count**: All inputs are identical and unnamed. Number of Inputs in the right-click menu sets how many there are, from 2 to 100. Each input after the second multiplies into the running product in turn.

**Converted inputs**: A wire of a different type is converted to the patch's type before multiplying. A Number wired into a point, Size or Color × fills every component with that number, so it scales all components evenly. On a Color ×, that includes alpha.

## How It Works

The patch multiplies the first two inputs, then multiplies that result by the third input, then the fourth, and so on. With inputs 2, 3 and 4 the output is 24. Inputs and output are never clamped: a Progress-typed × with 0.5 and 3 gives 1.5.

**Component by component.** Points, Size, Spacing, Edges, Corner Radius and Color multiply each component separately. This is not a dot product or a cross product. Position (2, 3) × (10, 100) gives (20, 300). Point 4D (1, 2, 3, 4) × (1, 2, 3, 4) gives (1, 4, 9, 16).

**Invalid results become 0.** After every multiplication step, any component that is not a valid number (NaN or infinite, for example after overflow) is set to 0. This applies to Number, Progress, the point types, Size Axis, Size and Color. Space Axis and Spacing results get no such cleanup.

**Loops.** Every input is read one item per loop index. The output has as many items as the longest input loop, and shorter loops repeat from the start. A loop of [1, 2, 3] × 10 gives [10, 20, 30]. [1, 2, 3, 4] × [10, 100] gives [10, 200, 30, 400].

**Index.** Inputs convert to whole numbers before multiplying, and the product stays a whole number. 12 × 19 gives 228. A Number wired in loses its fraction rather than rounding to the nearest: 2.7 becomes 2 and −2.7 becomes −2. A value within a very small tolerance of the next whole number counts as that number.

**Size Axis and Size.** Auto and Grow count as 0. The result is a fixed size unless either factor is a percentage, in which case the result is a percentage. Percentages are stored as fractions (50% is 0.5), so 50% × 50% gives 25%. Mixing units is a trap: a fixed 200 × 50% multiplies 200 by 0.5 and marks the result 100 as a percentage, which is 10000%, not 100 points. Size multiplies width by width and height by height under the same rules.

**Space Axis and Spacing.** Any non-fixed spacing counts as 0, and the result is always a fixed spacing.

**Color.** Red, green, blue and alpha each multiply separately, and the patch does not clamp them. Multiplying a color by (1, 0.5, 0.5, 1) keeps red and alpha and halves green and blue. For gradients, the colors at matching stops multiply when both gradients have the same number of stops. If the stop counts differ, that input is skipped and the product so far passes through unchanged.

**Zero is absorbing.** An input left at 0 makes the whole product 0 (or the zero of its type). This is the usual cause of a × that suddenly outputs nothing after you add an input.

The patch keeps nothing between frames. Each evaluation multiplies the current inputs from scratch.

## Examples

- **Parallax scroll** - Multiply a scroll offset by 0.3 to drive a background layer's Position so it moves slower than the foreground
- **Progress to degrees** - Multiply a 0–1 progress by 360 to get a rotation angle
- **Staggered layout** - Multiply a loop index by 60 to space each item in a loop 60 points apart
- **Combined opacity** - Multiply a fade-in progress by a visibility value so either one can hide the layer
- **Uniform scale** - Wire a single Number into a Size-typed × with a base size to grow both width and height together
- **Color tint** - Multiply a color by (1, 0.8, 0.6, 1) to warm it without changing its alpha
- **Reverse direction** - Multiply a drag translation by −1 to move a layer the opposite way

## Notes

- **Replace With**: The right-click menu can swap the × for +, -, ∕, Mod, Power, Max or Min, if the target supports the current type. The input count and the typed-in input values carry over.
- **Number of Inputs**: The patch has 2 inputs by default and can have up to 100. A new input left at 0 zeroes the output, so give it the value 1 if it should not change the product.
- To divide, use ∕. To raise a value to a power, use Power.

## JavaScript

```javascript
// Each input is a loop; shorter loops repeat, the output is as long as the longest.
const clean = (n) => (Number.isFinite(n) ? n : 0); // non-finite steps become 0

function multiplyComponents(a, b) {
  // numbers multiply directly; points, sizes and colors multiply component by component
  if (typeof a === "number") return clean(a * b);
  return a.map((v, i) => clean(v * b[i]));
}

function times(...inputs) {
  const loopCount = Math.max(...inputs.map((loop) => loop.length));
  const out = [];
  for (let i = 0; i < loopCount; i++) {
    let product = multiplyComponents(inputs[0][i % inputs[0].length], inputs[1][i % inputs[1].length]);
    for (let k = 2; k < inputs.length; k++) {
      product = multiplyComponents(product, inputs[k][i % inputs[k].length]);
    }
    out.push(product);
  }
  return out;
}

times([2], [3], [4]);                // [24]
times([[2, 3]], [[10, 100]]);        // [[20, 300]]  — not a dot product
times([1, 2, 3, 4], [10, 100]);      // [10, 200, 30, 400]
```

## Swift

```swift
import SwiftUI

// × on a Size: width × width, height × height
func times(_ a: CGSize, _ b: CGSize) -> CGSize {
    CGSize(width: a.width * b.width, height: a.height * b.height)
}

// A Number wired into a Size-typed × fills both axes, so it scales evenly
let grown = times(CGSize(width: 320, height: 200), CGSize(width: 1.5, height: 1.5)) // 480 × 300

// Number × Number: parallax background moving at 30% of the scroll speed
struct ParallaxBackground: View {
    var scrollOffset: CGFloat
    var body: some View {
        Image("background")
            .offset(y: scrollOffset * 0.3)
    }
}
```

## Sample

```json
{
  "identifier": 4241665664263944629,
  "builtin": "MULTIPLICATION",
  "prototype": "builtin.math.mul",
  "layerHierarchy": {
    "identifier": 0
  },
  "name": "×",
  "inputs": [
    {
      "identifier": 0,
      "tag": 0,
      "typeInfo": {"type": "FLOAT", "subtype": 0},
      "defaultValue": {},
      "editorData": {"type": "MAP", "mapVal": []},
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 0,
      "typeInfo": {"type": "FLOAT", "subtype": 0},
      "defaultValue": {},
      "editorData": {"type": "MAP", "mapVal": []},
      "loopBehavior": "Default",
      "virtualPortID": 0
    }
  ],
  "outputs": [
    {
      "identifier": 0,
      "tag": 1,
      "typeInfo": {"type": "FLOAT", "subtype": 0},
      "defaultValue": {},
      "editorData": {"type": "MAP", "mapVal": []},
      "loopBehavior": "Default",
      "virtualPortID": 0
    }
  ],
  "replaceableBuiltins": [
    "builtin.math.add",
    "builtin.math.sub",
    "builtin.math.mul",
    "builtin.math.div",
    "builtin.math.mod",
    "builtin.math.pow",
    "builtin.math.max",
    "builtin.math.min"
  ],
  "editorData": {
    "type": "MAP",
    "mapVal": [
      {
        "key": "inputCount",
        "value": {
          "type": "MAP",
          "mapVal": [
            {"key": "max", "value": {"type": "INTEGER", "intVal": 100}},
            {"key": "min", "value": {"type": "INTEGER", "intVal": 2}}
          ]
        }
      },
      {
        "key": "libraryInfo",
        "value": {
          "type": "MAP",
          "mapVal": [
            {"key": "aliases", "value": {"type": "ARRAY", "arrayVal": {"value": [
              {"type": "STRING", "strVal": "Multiply"},
              {"type": "STRING", "strVal": "Times"},
              {"type": "STRING", "strVal": "*"},
              {"type": "STRING", "strVal": "x"},
              {"type": "STRING", "strVal": "Math"}
            ]}}},
            {"key": "category", "value": {"type": "STRING", "strVal": "Math"}},
            {"key": "hotkeys", "value": {"type": "ARRAY", "arrayVal": {"value": [{"type": "STRING", "strVal": "⌥8"}]}}}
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
  "title": "builtin.math.mul instance",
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
      "const": "MULTIPLICATION"
    },
    "prototype": {
      "const": "builtin.math.mul"
    },
    "name": {
      "type": "string",
      "default": "\u00d7"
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
            "key": "inputCount",
            "value": {
              "type": "MAP",
              "mapVal": [
                {
                  "key": "max",
                  "value": {
                    "type": "INTEGER",
                    "intVal": 100
                  }
                },
                {
                  "key": "min",
                  "value": {
                    "type": "INTEGER",
                    "intVal": 2
                  }
                }
              ]
            }
          },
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
                          "strVal": "Multiply"
                        },
                        {
                          "type": "STRING",
                          "strVal": "Times"
                        },
                        {
                          "type": "STRING",
                          "strVal": "*"
                        },
                        {
                          "type": "STRING",
                          "strVal": "x"
                        },
                        {
                          "type": "STRING",
                          "strVal": "Math"
                        }
                      ]
                    }
                  }
                },
                {
                  "key": "category",
                  "value": {
                    "type": "STRING",
                    "strVal": "Math"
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
                          "strVal": "\u23258"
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
      "items": {
        "type": "object",
        "required": [],
        "properties": {}
      },
      "minItems": 2,
      "maxItems": 100
    },
    "outputs": {
      "type": "array",
      "prefixItems": [
        {
          "type": "object",
          "required": [
            "tag"
          ],
          "properties": {
            "tag": {
              "const": 1
            }
          }
        }
      ],
      "minItems": 1
    }
  },
  "oneOf": [
    {
      "title": "Index",
      "properties": {
        "inputs": {
          "items": {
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
      "title": "Number",
      "properties": {
        "inputs": {
          "items": {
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
          "items": {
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
          "items": {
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
          "items": {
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
          "items": {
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
          "items": {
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
          "items": {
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
          "items": {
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
      "title": "Progress",
      "properties": {
        "inputs": {
          "items": {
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
          "items": {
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
          "items": {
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
          "items": {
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
          "items": {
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
          "items": {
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
          "items": {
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
          "items": {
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
      "title": "Color (solid only)",
      "properties": {
        "inputs": {
          "items": {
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
