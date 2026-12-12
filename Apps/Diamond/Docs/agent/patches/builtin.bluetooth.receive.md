---
name: Bluetooth Receive
prototype: builtin.bluetooth.receive
category: Data
layer: false
container: false
stateful: true
deviceFunction: true
component: false
variableType: true
keywords: [bluetooth, ble, bluetooth low energy, receive, read, subscribe, notify, characteristic, peripheral, sensor, hardware, wireless, incoming data, raw data]
aliases: []
shortcut: null
libraryTags: []
availableInComponentsOnly: false
---

## Short Description

Listen to a characteristic on a connected Bluetooth device and output each value it sends.

## Pseudocode

```
bluetoothReceive(connection, characteristic) -> messagesForCharacteristicThisFrame ?? previousMessage  // subscribes once connected; holds last values
```

## Description

Bluetooth Receive subscribes to one characteristic on a Bluetooth device connected through a Bluetooth Device patch, and outputs the values that device sends for it. Message comes out as Text or Raw Data and keeps its last value until new matching data arrives. Use it to bring live readings from Bluetooth hardware into a prototype.

## Ports

### Inputs

| Name           | Type       | typeInfo                                       | Default               | Loop            | Category | Description                                                                 | Tag |
|----------------|------------|------------------------------------------------|-----------------------|-----------------|----------|-----------------------------------------------------------------------------|-----|
| Connection     | Connection | `PATCH_INDEX_PATH` subtype 1 (Connection)      | Empty (no connection) | Pass into Patch |          | The Bluetooth Device to listen to, wired from that patch's Connection output | 101 |
| Characteristic | Text       | `STRING`                                       | `""`                  | Pass into Patch |          | ID of the device characteristic to subscribe to and read values from      | 102 |

### Outputs

| Name    | Type     | typeInfo       | Default | Category | Description                                                                          | Tag |
|---------|----------|----------------|---------|----------|--------------------------------------------------------------------------------------|-----|
| Message | variable | `<T>` variable |         |          | Latest values received for the Characteristic, as text or raw bytes; held until new ones arrive | 201 |

### Variable types available

| Type | typeInfo |
|------|----------|
| Raw Data | `RAW_DATA` subtype 0 |
| Text | `STRING` subtype 0 |

## Port Notes

<!-- schema-trait: is_bluetooth -->

**Variable-type**: Only Message follows the patch's type. It is Text by default and can be switched to Raw Data. Connection and Characteristic are fixed. The type only changes how the received bytes come out: as text, or untouched as Raw Data.

**Connection** takes a Bluetooth Device patch's Connection output. It doesn't carry data. It points this patch at that device, and several Bluetooth Receive patches can share one Bluetooth Device, each listening to its own Characteristic. In the editor the port shows a connection icon, faded when nothing is connected.

**Loops**: The patch reads only the first item of Connection and of Characteristic. To read several characteristics, use one Bluetooth Receive per characteristic. Message is not tied to the inputs' loop counts. It holds one item for each matching value received on the latest frame that had any.

## How It Works

**Subscribing.** The patch asks the device to send updates for the Characteristic when all three of these hold:
- Characteristic is not empty.
- The patch has seen the device report that it's connected.
- One of these just happened: the device just connected, the Characteristic changed, or the Connection changed.

Subscribing also asks the device for the characteristic's current value, so Message usually fills in once right after subscribing and then updates each time the device sends a new value. If the device disconnects and reconnects, the patch subscribes again by itself.

**Connecting order.** You can type the Characteristic before the device connects. The patch waits and subscribes when the connection comes up. The patch tracks connection state only from what it sees while it is watching. If you wire a newly placed Bluetooth Receive to a Bluetooth Device that is already connected, it won't subscribe until that device reconnects. Toggling the Bluetooth Device's Connect off and on fixes this.

**Filtering.** The device can report values for many characteristics. This patch keeps only those whose characteristic ID matches Characteristic exactly, as text. Any difference in spelling or case means no match. The ID must be written the way the device reports it. Values for other characteristics, read errors and values without a characteristic ID are skipped.

**Holding and replacing.** Message keeps its last value across frames. It changes only when matching data arrives, and then the new values replace the old ones. If three matching notifications arrive between two frames, Message becomes a loop of three, in arrival order. On the next frame with new data it is replaced again. A frame with no new data, or with only non-matching data, leaves Message as it was.

**Repeated values.** Each newly received value is marked as changed even if it equals the previous one. A device sending "1" twice gives two separate changes downstream, for example two pulses from a Pulse on Change.

**Text vs Raw Data.** All Bluetooth data arrives as bytes. With Message set to Text, the bytes are turned into text byte for byte, with no other decoding. With Raw Data they pass through unchanged, which suits binary sensor formats.

**Disconnecting the wire.** If Connection becomes empty, the patch stops watching that device and resets Message to empty text or empty Raw Data. Switching to a different device does not reset Message. The old value stays until the new device sends matching data.

**Changing Characteristic.** A new Characteristic subscribes to the new ID. The old subscription is never cancelled: there is no unsubscribe anywhere in the code. Message keeps the old characteristic's last value until a value for the new one arrives.

**Errors.** This patch has no error output. If a subscribe request reaches a device that isn't connected, the error ("Subscribe to a closed connection.") shows on the Bluetooth Device patch's Error output, and that patch's Connected goes false.

## Examples

- **Heart-rate display** - Subscribe to a fitness sensor's measurement characteristic in Raw Data mode, keeping the device's exact bytes for decoding into a beats-per-minute readout
- **Hardware button** - Receive "pressed"/"released" text from a microcontroller and feed it to Pulse on Change to trigger an animation each time
- **Sensor dial** - Read a potentiometer value sent as text from a dev board, convert it to a number and rotate a dial layer
- **Two-way device chat** - Pair with Bluetooth Send on the same Bluetooth Device: send commands on one characteristic and show replies from another
- **Multi-sensor dashboard** - Wire one Bluetooth Device into several Bluetooth Receive patches, each with a different Characteristic, to show temperature, humidity and battery side by side
- **Battery indicator** - Read a peripheral's battery characteristic once on connect and show its level in a status bar

## Notes

- Needs a Bluetooth Device patch for its Connection. Bluetooth Manager scans for devices and lists their IDs and services. Bluetooth Send writes to a characteristic on the same connection.
- Bluetooth Receive is in the Bluetooth capability group with Bluetooth Manager, Bluetooth Device and Bluetooth Send. If any of these is in a document, that document is marked as using Bluetooth.
- The device-side code traced here is the Apple implementation in the Mac app's renderer. Other platforms' Bluetooth handling was not traced.

## JavaScript

```javascript
// One Bluetooth Receive: subscribe once the device is connected, then output
// the values that arrived for our characteristic. Hold the last values otherwise.
class BluetoothReceive {
  constructor(type = "text") {           // "text" | "rawData"
    this.type = type;
    this.deviceConnected = false;
    this.message = [type === "text" ? "" : new Uint8Array()];
  }

  evaluate({ connection, characteristic, connectionChanged, characteristicChanged,
             connectionEvents, received, subscribe }) {
    if (connectionChanged && !connection) {
      this.message = [this.type === "text" ? "" : new Uint8Array()];
    }
    if (!connection) return this.message;

    let justConnected = false;
    const state = connectionEvents.at(-1);           // latest connected/disconnected report, if any
    if (state !== undefined) {
      justConnected = !this.deviceConnected && state;
      this.deviceConnected = state;
    }

    if (characteristic && this.deviceConnected &&
        (characteristicChanged || connectionChanged || justConnected)) {
      subscribe(connection, characteristic);         // device notifies + sends current value
    }

    const matches = received
      .filter(r => r.characteristicUUID === characteristic)   // exact text match
      .map(r => this.type === "text" ? new TextDecoder().decode(r.bytes) : r.bytes);

    if (matches.length) this.message = matches;     // each marked "changed", even repeats
    return this.message;
  }
}
```

## Swift

```swift
import CoreBluetooth

// The patch's role in CoreBluetooth terms: subscribe to one characteristic
// on a connected peripheral and publish each value it sends.
final class BluetoothReceive: NSObject, CBPeripheralDelegate, ObservableObject {
    @Published var message: [Data] = [Data()]    // Raw Data mode; Text mode decodes each to String
    let characteristicID: String

    init(characteristicID: String) { self.characteristicID = characteristicID }

    func deviceDidConnect(_ peripheral: CBPeripheral, characteristic: CBCharacteristic) {
        guard !characteristicID.isEmpty else { return }
        peripheral.setNotifyValue(true, for: characteristic)  // subscribe
        peripheral.readValue(for: characteristic)             // fetch the current value too
    }

    func peripheral(_ peripheral: CBPeripheral,
                    didUpdateValueFor characteristic: CBCharacteristic,
                    error: Error?) {
        guard error == nil,
              characteristic.uuid.uuidString == characteristicID,  // exact match
              let value = characteristic.value else { return }
        message = [value]   // replaces the previous value; held until the next one
    }
}
```

## Sample

```json
{
  "identifier": 1771065711004178915,
  "builtin": "BLUETOOTH_RECEIVE",
  "prototype": "builtin.bluetooth.receive",
  "layerHierarchy": {
    "identifier": 0
  },
  "name": "Bluetooth Receive",
  "inputs": [
    {
      "identifier": 0,
      "tag": 101,
      "name": "Connection",
      "typeInfo": {
        "type": "PATCH_INDEX_PATH",
        "subtype": 1
      },
      "defaultValue": {
        "type": "PATCH_INDEX_PATH",
        "patchIndexPathVal": {}
      },
      "editorData": {
        "type": "MAP",
        "mapVal": []
      },
      "loopBehavior": "InputPassthrough",
      "virtualPortID": 0
    },
    {
      "identifier": 0,
      "tag": 102,
      "name": "Characteristic",
      "typeInfo": {
        "type": "STRING",
        "subtype": 0
      },
      "defaultValue": {
        "type": "STRING",
        "strVal": ""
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
      "tag": 201,
      "name": "Message",
      "typeInfo": {
        "type": "STRING",
        "subtype": 0
      },
      "defaultValue": {
        "type": "STRING",
        "strVal": ""
      },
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
              "key": "category",
              "value": {
                "type": "STRING",
                "strVal": "Data"
              }
            },
            {
              "key": "isDefaultVariant",
              "value": {
                "type": "BOOLEAN",
                "boolVal": true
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
  "title": "builtin.bluetooth.receive instance",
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
      "const": "BLUETOOTH_RECEIVE"
    },
    "prototype": {
      "const": "builtin.bluetooth.receive"
    },
    "name": {
      "type": "string",
      "default": "Bluetooth Receive"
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
                    "strVal": "Data"
                  }
                },
                {
                  "key": "isDefaultVariant",
                  "value": {
                    "type": "BOOLEAN",
                    "boolVal": true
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
              "const": "Connection",
              "description": "The Bluetooth Device to listen to, wired from that patch's Connection output"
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
              "const": 101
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
              "const": "Characteristic",
              "description": "ID of the device characteristic to subscribe to and read values from"
            },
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
            },
            "tag": {
              "const": 102
            }
          }
        }
      ],
      "minItems": 2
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
              "const": "Message",
              "description": "Latest values received for the Characteristic, as text or raw bytes; held until new ones arrive"
            },
            "tag": {
              "const": 201
            }
          }
        }
      ],
      "minItems": 1
    }
  },
  "oneOf": [
    {
      "title": "Text",
      "properties": {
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
      "title": "Raw Data",
      "properties": {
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
