---
name: Equals Exactly
prototype: builtin.compare.eq
category: Logic
layer: false
container: false
stateful: false
deviceFunction: false
component: false
variableType: true
keywords: [equals, equal, equality, same, match, matches, identical, compare, comparison, condition, if, check, "==", is equal, all equal, text match]
aliases: ["=", "Conditional"]
shortcut: ⌥⇧E
libraryTags: ["unimportant"]
availableInComponentsOnly: false
---

## Short Description

Check whether two or more values are exactly the same.

## Pseudocode

```
equalsExactly(a, b, ...) -> a == b && b == c && ...  // Number is exact; points and colors allow only rounding error
```

## Description

Equals Exactly outputs true when all of its inputs hold the same value, and false otherwise. It works with any value type, including numbers, text, points, colors, sizes, JSON and media assets, and starts with 2 inputs that can be expanded to 100. Use it to turn "is this value equal to that one?" into a Boolean that can drive logic, switches and layer properties.

## Ports

### Inputs

| Name | Type     | typeInfo       | Default       | Loop           | Category | Description                                       | Tag |
|------|----------|----------------|---------------|----------------|----------|---------------------------------------------------|-----|
|      | variable | `<T>` variable | `<T> default` | Loop the Patch |          | First value to compare                            |     |
|      | variable | `<T>` variable | `<T> default` | Loop the Patch |          | Value that must match the input above it          |     |

### Outputs

| Name | Type    | typeInfo  | Default | Category | Description                                     | Tag |
|------|---------|-----------|---------|----------|-------------------------------------------------|-----|
|      | Boolean | `BOOLEAN` |         |          | True when every input matches the one before it | 1   |

Its right-click menu offers 2 to 100 inputs.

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

**Variable-type**: Every input shares one type, chosen as a patch setting. Inputs added from the Number of Inputs menu take that type too. The output is always a Boolean, whatever type is chosen.

<!-- schema-trait: is_any_type -->

**Unnamed inputs**: None of the inputs has a name. They're identified by position, and all of them do the same job. Each input from the second onward is compared with the input directly above it.

**Conversion**: A value connected from a different type is converted to the chosen type before it's compared. On a Number patch, the text "3" becomes 3 and true becomes 1. On an Index patch, 2.7 becomes 2.

## How It Works

The patch compares the first input with the second, then the second with the third, and so on. It outputs true only if every pair matches. As soon as one pair differs, it stops checking the rest. For example, 3, 3, 3 gives true, while 3, 2, 4 and 3, 4, 2 both give false.

How strict "exactly" is depends on the chosen type:

- **Number and Progress** compare with no tolerance at all. 0.1 + 0.2 does not equal 0.3, because floating-point arithmetic leaves the sum a tiny bit off. A result that's invalid as a number (NaN) never equals anything, not even another NaN.
- **Index** compares whole numbers exactly. A connected decimal number is converted to a whole number first, dropping the fractional part, so 2.1 and 2.7 both become 2 and count as equal. Values within 0.000005 of the next whole number (0.00005 above 1000) round up to it, so 2.999999 becomes 3 but 2.99999 becomes 2.
- **Point 3D, Point 4D, Position, Anchor, Edges and Corner Radius** compare each component separately. The tolerance only covers floating-point rounding error. A 2D point of (0.1 + 0.2, 0) does equal (0.3, 0), even though the same comparison fails on a Number.
- **Size Axis, Size, Space Axis and Spacing** match only when the kind of value and the amount both match. For example, a fixed size of 100 does not equal a percentage of 100. Amounts use the same rounding-error tolerance.
- **Color** matches when the gradient type, every gradient stop, the start and end positions and the radial ratio all match. Stop colors use the rounding-error tolerance. Stop positions and the ratio compare exactly.
- **Text** must match character for character, so the comparison is case-sensitive: "Hello" does not equal "hello".
- **Boolean and Pulse** compare true or false directly.
- **JSON** compares the full structure and value types. The number 1 does not equal the text "1".
- **Image, Video, Sound, Keyframes, Lottie Animation, 3D Model, Photo Library Asset and Spark Effect** match when the inputs refer to the same asset. The asset's contents are not compared.

Each input is read one item per loop index, so any looped input loops the whole patch. The output is as long as the longest input, and shorter inputs repeat from their start to fill it. For example, with a first input of [1, 2, 3] and a second input of 2, the output is [false, true, false].

The patch keeps no state. It recalculates from its current inputs on every evaluation.

A newly placed patch outputs true, because all of its inputs start at the same default value.

## Examples

- **Selected tab highlight** - Compare a tab's index with the current selection index to light up only the active tab
- **Text input match** - Check whether typed text equals a target word to unlock the next step of a flow
- **State check** - Compare a state number with a fixed value such as 2 to show a panel only in that state
- **Looped list selection** - Feed a loop of row indices against one selected index to get a true/false per row
- **All toggles on** - Expand to several Boolean inputs plus a true value to confirm every toggle matches
- **Same image check** - Compare two Image inputs to detect when a picker returns the asset already shown
- **Inverted condition** - Pair with Not to act when a value is anything other than a specific one

## Notes

- For numbers that come from arithmetic or animation, use Equals instead. It compares a First Value and a Second Value within a Tolerance you set. On Equals Exactly, a computed Number has to match to the last bit.
- The right-click menu's Replace With submenu offers Greater Than, Less Than, Greater or Equal and Less or Equal. It only lists the ones that have a variant for the patch's current type.
- The number of inputs is set from the right-click menu's Number of Inputs submenu, from 2 to 100.

## JavaScript

```javascript
// Each input is compared with the one before it; any mismatch makes the result false.
function equalsExactly(...inputs) {
  for (let i = 1; i < inputs.length; i++) {
    if (!isSame(inputs[i - 1], inputs[i])) return false;
  }
  return true;
}

// Numbers, booleans and text: strict equality (NaN !== NaN, "a" !== "A").
// Points: per component, allowing only floating-point rounding error.
const closeEnough = (a, b) =>
  Math.abs(a - b) < Number.EPSILON * Math.abs(a + b) || Math.abs(a - b) < Number.MIN_VALUE;

function isSame(a, b) {
  if (Array.isArray(a)) return a.length === b.length && a.every((v, i) => closeEnough(v, b[i]));
  return a === b;
}

// Looped inputs: evaluated per index, shorter loops wrap.
equalsExactly(0.1 + 0.2, 0.3);          // false — Number is exact
isSame([0.1 + 0.2, 0], [0.3, 0]);       // true  — point components tolerate rounding
```

## Swift

```swift
// Equals Exactly maps to Equatable over all inputs.
func equalsExactly<T: Equatable>(_ values: [T]) -> Bool {
    zip(values, values.dropFirst()).allSatisfy { $0 == $1 }
}

// SwiftUI: drive a view from the comparison.
struct TabButton: View {
    let index: Int
    @Binding var selectedIndex: Int

    var body: some View {
        Text("Tab \(index)")
            .foregroundStyle(equalsExactly([index, selectedIndex]) ? .blue : .gray)
            .onTapGesture { selectedIndex = index }
    }
}
```

## Sample

```json
{
  "identifier": 2365605795663430000,
  "builtin": "COMPARE_EQ",
  "prototype": "builtin.compare.eq",
  "layerHierarchy": {
    "identifier": 0
  },
  "name": "Equals Exactly",
  "inputs": [
    {
      "identifier": 0,
      "tag": 0,
      "typeInfo": {
        "type": "FLOAT",
        "subtype": 0
      },
      "defaultValue": {},
      "editorData": {
        "type": "MAP",
        "mapVal": []
      },
      "loopBehavior": "Default",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 0,
      "typeInfo": {
        "type": "FLOAT",
        "subtype": 0
      },
      "defaultValue": {},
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
      "tag": 1,
      "typeInfo": {
        "type": "BOOLEAN",
        "subtype": 0
      },
      "defaultValue": {
        "type": "BOOLEAN",
        "boolVal": true
      },
      "editorData": {
        "type": "MAP",
        "mapVal": []
      },
      "loopBehavior": "Default",
      "virtualPortID": 0
    }
  ],
  "replaceableBuiltins": [
    "builtin.compare.eq",
    "builtin.compare.gt",
    "builtin.compare.gteq",
    "builtin.compare.lt",
    "builtin.compare.lteq"
  ],
  "editorData": {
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
                      "strVal": "="
                    },
                    {
                      "type": "STRING",
                      "strVal": "Conditional"
                    }
                  ]
                }
              }
            },
            {
              "key": "category",
              "value": {
                "type": "STRING",
                "strVal": "Logic"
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
                      "strVal": "⌥⇧E"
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
                      "strVal": "unimportant"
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
  "title": "builtin.compare.eq instance",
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
      "const": "COMPARE_EQ"
    },
    "prototype": {
      "const": "builtin.compare.eq"
    },
    "name": {
      "type": "string",
      "default": "Equals Exactly"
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
                          "strVal": "="
                        },
                        {
                          "type": "STRING",
                          "strVal": "Conditional"
                        }
                      ]
                    }
                  }
                },
                {
                  "key": "category",
                  "value": {
                    "type": "STRING",
                    "strVal": "Logic"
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
                          "strVal": "\u2325\u21e7E"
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
                          "strVal": "unimportant"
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
            "typeInfo",
            "tag"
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
            },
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
        }
      }
    },
    {
      "title": "Boolean",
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
                    "const": "BOOLEAN"
                  },
                  "subtype": {
                    "const": 0
                  }
                }
              }
            }
          }
        }
      }
    },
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
        }
      }
    },
    {
      "title": "Image",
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
                    "const": "IMAGE"
                  },
                  "subtype": {
                    "const": 0
                  }
                }
              }
            }
          }
        }
      }
    },
    {
      "title": "Video",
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
                    "const": "VIDEO"
                  },
                  "subtype": {
                    "const": 0
                  }
                }
              }
            }
          }
        }
      }
    },
    {
      "title": "Sound",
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
                    "const": "SOUND"
                  },
                  "subtype": {
                    "const": 0
                  }
                }
              }
            }
          }
        }
      }
    },
    {
      "title": "Bezier",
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
                    "const": "PATH"
                  },
                  "subtype": {
                    "const": 0
                  }
                }
              }
            }
          }
        }
      }
    },
    {
      "title": "Text",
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
                    "const": "STRING"
                  },
                  "subtype": {
                    "const": 0
                  }
                }
              }
            }
          }
        }
      }
    },
    {
      "title": "JSON",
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
                    "const": "UNSTRUCTURED"
                  },
                  "subtype": {
                    "const": 0
                  }
                }
              }
            }
          }
        }
      }
    },
    {
      "title": "DATAFILE",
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
                    "const": "DATAFILE"
                  },
                  "subtype": {
                    "const": 0
                  }
                }
              }
            }
          }
        }
      }
    },
    {
      "title": "SCRIPT",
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
                    "const": "SCRIPT"
                  },
                  "subtype": {
                    "const": 0
                  }
                }
              }
            }
          }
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
        }
      }
    },
    {
      "title": "TEXT_ATTRIBUTES",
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
                    "const": "TEXT_ATTRIBUTES"
                  },
                  "subtype": {
                    "const": 0
                  }
                }
              }
            }
          }
        }
      }
    },
    {
      "title": "Keyframes",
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
                    "const": "KEYFRAMES"
                  },
                  "subtype": {
                    "const": 0
                  }
                }
              }
            }
          }
        }
      }
    },
    {
      "title": "Photo Library Asset",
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
                    "const": "PHOTO_LIBRARY_ASSET"
                  },
                  "subtype": {
                    "const": 0
                  }
                }
              }
            }
          }
        }
      }
    },
    {
      "title": "Spark Effect",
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
                    "const": "SPARK_EFFECT"
                  },
                  "subtype": {
                    "const": 0
                  }
                }
              }
            }
          }
        }
      }
    },
    {
      "title": "Layer Effects",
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
                    "const": "LAYER_EFFECTS"
                  },
                  "subtype": {
                    "const": 0
                  }
                }
              }
            }
          }
        }
      }
    },
    {
      "title": "Lottie Animation",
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
                    "const": "LOTTIE_ANIMATION"
                  },
                  "subtype": {
                    "const": 0
                  }
                }
              }
            }
          }
        }
      }
    },
    {
      "title": "3D Model",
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
                    "const": "MODEL_3D"
                  },
                  "subtype": {
                    "const": 0
                  }
                }
              }
            }
          }
        }
      }
    },
    {
      "title": "Raw Data",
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
                    "const": "RAW_DATA"
                  },
                  "subtype": {
                    "const": 0
                  }
                }
              }
            }
          }
        }
      }
    },
    {
      "title": "Color",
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
                    "const": "COLOR"
                  },
                  "subtype": {
                    "const": 0
                  }
                }
              }
            }
          }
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
        }
      }
    },
    {
      "title": "Pulse",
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
                    "const": "BOOLEAN"
                  },
                  "subtype": {
                    "const": 1
                  }
                }
              }
            }
          }
        }
      }
    },
    {
      "title": "Layer",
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
                    "const": "UNSTRUCTURED"
                  },
                  "subtype": {
                    "const": 1
                  }
                }
              }
            }
          }
        }
      }
    },
    {
      "title": "Connection",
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
                    "const": "PATCH_INDEX_PATH"
                  },
                  "subtype": {
                    "const": 1
                  }
                }
              }
            }
          }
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
