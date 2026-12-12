/*
 * Copyright (c) Meta Platforms, Inc. and affiliates.
 *
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *     http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */

#import "DEMCPDescribeTool.h"

#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DEDocument.h>
#import <EditorLib/DEDocumentController.h>
#import <EditorLib/DEDocumentRegistry.h>
#import <EditorLib/DEModelController.h>
#import <EditorLib/DEPatchLibrary.h>
#import <EditorLib/DEPatchLibraryInfo.h>
#import <EditorLib/DEPatchLibraryMain.h>
#import <EditorMCP/DEMCPAgentDocs.h>
#import <EditorMCP/DEMCPContainerReader.h>
#import <EditorMCP/DEMCPLibraryMainLookup.h>
#import <EditorMCP/DEMCPValueEncoder.h>
#import <EngineTypeAdapter/objc_interop.h>
#import <MCPServer/DEMCPToolResult.h>
#import <Model/DECommonPatches.h>
#import <Model/DECompactIdentifierRegistry.h>
#import <Model/DELibraryInstance.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchEditorData+Defines.h>
#import <Model/DEPatchInstance+TypeVariance.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel.h>
#import <Model/DETypeInfo.h>
#import <Model/DETypeInfo+Factories.h>
#import <Model/DEValueType.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSArray+DAdditions.h>
#import <diamond/foundation/layer_ports.h>

NS_ASSUME_NONNULL_BEGIN

/// The value types agents meet, with the read format's form for each (`Docs/plans/OrigamiMCPReadFormat.md`, Values &
/// types). Names are the Editor's (`DEValueTypeLUT`), plus none: unnamed pairs read as one of these (`DEMCPTypeName`).
static NSArray<NSDictionary<NSString *, id> *> *_typeCatalog(void)
{
  return @[
    @{@"type" : @"Number",
      @"form" : @"a number",
      @"example" : @9},
    @{@"type" : @"Progress",
      @"form" : @"a number, usually 0 to 1",
      @"example" : @0.5},
    @{@"type" : @"Duration",
      @"form" : @"seconds",
      @"example" : @1.5},
    @{@"type" : @"Rotation",
      @"form" : @"degrees",
      @"example" : @45},
    @{@"type" : @"Boolean",
      @"form" : @"true or false",
      @"example" : @YES},
    @ {@"type" : @"Pulse", @"form" : @"no stored value: only connected ({ from })", @"example" : [NSNull null]},
    @{@"type" : @"Index",
      @"form" : @"an integer",
      @"example" : @3},
    @{@"type" : @"Loop Index",
      @"form" : @"an integer",
      @"example" : @3},
    @ {@"type" : @"Enum", @"form" : @"the menu label (the port's options)", @"example" : @"Three"},
    @ {@"type" : @"Position Type", @"form" : @R"("Relative" or "Absolute")", @"example" : @"Relative"},
    @ {@"type" : @"Text", @"form" : @"a string", @"example" : @"Hello"},
    @{
      @"type" : @"Font",
      @"form" : @"a font name, or { name, <axis>: value } for variable fonts",
      @"example" : @ {@"name" : @"RobotoFlex", @"wght" : @650}
    },
    @ {
      @"type" : @"Keystroke",
      @"form" : @"the key as a string (arrow and function keys are AppKit private-use characters)",
      @"example" : @"x"
    },
    @{@"type" : @"Position",
      @"form" : @"{ X, Y }",
      @"example" : @ {@"X" : @120, @"Y" : @80}},
    @{@"type" : @"Anchor",
      @"form" : @"{ X, Y }, 0 to 1 in the parent",
      @"example" : @ {@"X" : @0.5, @"Y" : @0.5}},
    @{@"type" : @"Point 3D",
      @"form" : @"{ X, Y, Z }",
      @"example" : @ {@"X" : @1, @"Y" : @2, @"Z" : @0}},
    @{@"type" : @"Point 4D",
      @"form" : @"{ X, Y, Z, W }",
      @"example" : @ {@"X" : @1, @"Y" : @2, @"Z" : @3, @"W" : @4}},
    @{@"type" : @"Rotation 3D",
      @"form" : @"{ X, Y, Z } in degrees",
      @"example" : @ {@"X" : @0, @"Y" : @45, @"Z" : @0}},
    @{@"type" : @"Edges",
      @"form" : @"{ T, R, B, L }",
      @"example" : @ {@"T" : @8, @"R" : @16, @"B" : @8, @"L" : @16}},
    @{
      @"type" : @"Corner Radius",
      @"form" : @"{ TL, TR, BL, BR }",
      @"example" : @ {@"TL" : @20, @"TR" : @20, @"BL" : @0, @"BR" : @0}
    },
    @ {@"type" : @"Size Axis", @"form" : @R"(points, "80%", "Auto" or "Grow")", @"example" : @"Grow"},
    @{@"type" : @"Size",
      @"form" : @"{ W, H }, each a Size Axis",
      @"example" : @ {@"W" : @"Grow", @"H" : @"50%"}},
    @{@"type" : @"Space Axis",
      @"form" : @R"(points, "Evenly" or "Between")",
      @"example" : @8},
    @{@"type" : @"Spacing",
      @"form" : @"{ X, Y }, each a Space Axis",
      @"example" : @ {@"X" : @"Evenly", @"Y" : @0}},
    @{
      @"type" : @"Color",
      @"form" : @"{ R, G, B, A } 0 to 1, or { gradient: { type, start, end, stops } }; writes also take \"#RRGGBB\"",
      @"example" : @ {@"R" : @1, @"G" : @0.231, @"B" : @0.188, @"A" : @1}
    },
    @{
      @"type" : @"Color (solid only)",
      @"form" : @"{ R, G, B, A } 0 to 1, no gradient",
      @"example" : @ {@"R" : @0, @"G" : @0, @"B" : @0, @"A" : @1}
    },
    @{
      @"type" : @"Image",
      @"form" : @"{ resource, name }",
      @"example" : @ {@"resource" : @"r4f2a1", @"name" : @"photo.png"}
    },
    @{
      @"type" : @"Video",
      @"form" : @"{ resource, name }",
      @"example" : @ {@"resource" : @"r9c01b", @"name" : @"clip.mp4"}
    },
    @{
      @"type" : @"Sound",
      @"form" : @"{ resource, name }",
      @"example" : @ {@"resource" : @"r22d3e", @"name" : @"tap.wav"}
    },
    @{
      @"type" : @"3D Model",
      @"form" : @"{ resource, name }",
      @"example" : @ {@"resource" : @"r7e44a", @"name" : @"chair.usdz"}
    },
    @{
      @"type" : @"Lottie Animation",
      @"form" : @"{ resource, name }",
      @"example" : @ {@"resource" : @"r5b6c7", @"name" : @"loader.json"}
    },
    @{
      @"type" : @"Keyframes",
      @"form" : @"{ resource, name }",
      @"example" : @ {@"resource" : @"r1a2b3", @"name" : @"motion.kf"}
    },
    @{
      @"type" : @"Bezier",
      @"form" :
        @"path elements: { type: moveTo | lineTo | curveTo | quadCurveTo | arc | closePath, point, curveFrom, curveTo }",
      @"example" : @[
        @{@"type" : @"moveTo",
          @"point" : @ {@"X" : @0, @"Y" : @0}},
        @{@"type" : @"lineTo",
          @"point" : @ {@"X" : @100, @"Y" : @0}}
      ]
    },
    @{@"type" : @"Layer",
      @"form" : @"{ layer: <layer id> } or { layer: null }",
      @"example" : @ {@"layer" : @"c7a1f"}},
    @{
      @"type" : @"JSON",
      @"form" : @"{ json: <any JSON> } (Text Attributes use this form too)",
      @"example" : @ {@"json" : @ {@"key" : @"value"}}
    },
    @{
      @"type" : @"Layer Effects",
      @"form" : @"runtime only: [{ effect: <effect patch prototype>, inputs }]",
      @"example" : @[
        @{@"effect" : @"builtin.blurLayerEffect",
          @"inputs" : @ {@"Radius" : @10}}
      ]
    },
    @{
      @"type" : @"Raw Data",
      @"form" : @"runtime only: { rawData: { bytes: N } }",
      @"example" : @ {@"rawData" : @ {@"bytes" : @128}}
    },
    @ {@"type" : @"Connection", @"form" : @"runtime only (network and device connections)", @"example" : [NSNull null]},
    @ {@"type" : @"Photo Library Asset", @"form" : @"runtime only", @"example" : [NSNull null]},
  ];
}

/// Spark Effects, which Origami no longer supports: documents can still have them, and read shows them, but describe
/// does not offer them.
static BOOL _isUnsupportedPrototype(NSString *prototype)
{
  return
    [prototype isEqualToString:DEPatchPrototypeSparkEffect] || [prototype isEqualToString:DEPatchPrototypeSparkPlayer];
}

static BOOL _isUnsupportedType(DETypeInfo *typeInfo)
{
  return typeInfo.type == DEValueType::SPARK_EFFECT;
}

static NSString *_kind(DEPatchLibraryInfo *info)
{
  return info.type == DEPatchTypeLayer ? @"layer" : @"patch";
}

/// Every patch and layer the patch and layer picker offers (built-ins, installed libraries and, with a document, its own
/// components), including those it hides, in the picker's order for `search` (by name without one).
static NSArray<DEPatchLibraryMain *> *
_libraryMains(DEPatchLibrary *library, DEModelController *_Nullable modelController, NSString *search)
{
  NSArray<DEPatchLibraryMain *> *const patches = [library patchInfosForSearch:search
                                                                     withType:DEPatchTypeNormal
                                                                     platform:@""
                                                                         port:nil
                                                                   showHidden:YES
                                                              modelController:modelController
                                                         insertingInComponent:YES];
  NSArray<DEPatchLibraryMain *> *const layers = [library patchInfosForSearch:search
                                                                    withType:DEPatchTypeLayer
                                                                    platform:@""
                                                                        port:nil
                                                                  showHidden:YES
                                                             modelController:modelController
                                                        insertingInComponent:YES];
  return [[patches arrayByAddingObjectsFromArray:layers] filter:^BOOL(DEPatchLibraryMain *main) {
    return !_isUnsupportedPrototype(main.libraryInfo.prototype);
  }];
}

/// One line for lists: the agent documentation's short description, else the first paragraph of the library's.
static NSString *_about(DEPatchLibraryInfo *info, DEMCPAgentDocs *docs)
{
  NSString *const documented = [docs textForKey:@"shortDescription" prototype:info.prototype];
  if (documented) {
    return documented;
  }
  NSString *const about = info.about ?: @"";
  const NSRange paragraphEnd = [about rangeOfString:@"\n\n"];
  return paragraphEnd.location == NSNotFound ? about : [about substringToIndex:paragraphEnd.location];
}

static NSDictionary<NSString *, id> *_listEntry(DEPatchLibraryMain *main, DEMCPAgentDocs *docs)
{
  DEPatchLibraryInfo *const info = main.libraryInfo;
  return @ {@"prototype" : info.prototype, @"name" : info.name, @"about" : _about(info, docs)};
}

static NSArray<NSString *> *_fieldNames(void)
{
  return @[
    @"about",
    @"keywords",
    @"pseudocode",
    @"description",
    @"inputs",
    @"outputs",
    @"howItWorks",
    @"notes",
    @"examples",
    @"code"
  ];
}

static NSArray<DEPatchLibraryMain *> *
_searchMains(NSArray<DEPatchLibraryMain *> *mains, NSString *search, DEMCPAgentDocs *docs)
{
  NSArray<NSString *> *const words = [[search.lowercaseString
    componentsSeparatedByCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet] filter:^BOOL(NSString *word) {
    return word.length > 0;
  }];
  if (words.count == 0) {
    return mains;
  }
  NSString *const query = [words componentsJoinedByString:@" "];
  NSMutableArray<NSMutableArray<DEPatchLibraryMain *> *> *const buckets = [NSMutableArray array];
  for (NSUInteger index = 0; index < 12; index++) {
    [buckets addObject:[NSMutableArray array]];
  }
  for (DEPatchLibraryMain *main in mains) {
    DEPatchLibraryInfo *const info = main.libraryInfo;
    NSString *const name = info.name.lowercaseString;
    NSArray<NSString *> *const keywords =
      [DESafeArray([docs entryForPrototype:info.prototype][@"keywords"]) ?: @[] map:^id _Nullable(id keyword) {
        return DESafeCastToClass(keyword, NSString);
      }];
    NSArray<NSString *> *const text = @[
      name,
      [info.aliases componentsJoinedByString:@" "].lowercaseString ?: @"",
      [keywords componentsJoinedByString:@" "].lowercaseString,
      [docs textForKey:@"shortDescription" prototype:info.prototype].lowercaseString ?: @"",
    ];
    NSUInteger tier = 0;
    for (NSString *word in words) {
      const NSUInteger field = [text indexOfObjectPassingTest:^BOOL(NSString *value, NSUInteger index, BOOL *stop) {
        return [value containsString:word];
      }];
      if (field == NSNotFound) {
        tier = NSNotFound;
        break;
      }
      if (field > tier) {
        tier = field;
      }
    }
    if (tier != NSNotFound) {
      const NSUInteger nameRank = [name isEqualToString:query] ? 0 : ([name hasPrefix:query] ? 1 : 2);
      [buckets[tier * 3 + nameRank] addObject:main];
    }
  }
  NSMutableArray<DEPatchLibraryMain *> *const matches = [NSMutableArray array];
  for (NSArray<DEPatchLibraryMain *> *bucket in buckets) {
    [matches addObjectsFromArray:bucket];
  }
  return matches;
}

/// `name` → description from the library's parallel arrays.
static NSDictionary<NSString *, NSString *> *_libraryPortDescriptions(NSArray<NSString *> *names,
                                                                      NSArray<NSString *> *descriptions)
{
  NSMutableDictionary<NSString *, NSString *> *const byName = [NSMutableDictionary dictionary];
  [names enumerateObjectsUsingBlock:^(NSString *name, NSUInteger index, BOOL *stop) {
    NSString *const description = index < descriptions.count ? descriptions[index] : nil;
    if (description.length > 0) {
      byName[name] = description;
    }
  }];
  return byName;
}

static NSArray<NSDictionary<NSString *, id> *> *_portEntries(NSArray<DEPortModel *> *ports,
                                                             NSString *direction,
                                                             BOOL isBuiltin,
                                                             NSIndexSet *variableIndexes,
                                                             NSIndexSet *expandableIndexes,
                                                             DEPatchLibraryInfo *info,
                                                             DEMCPValueEncoder *encoder,
                                                             DEMCPAgentDocs *docs)
{
  const BOOL isInput = [direction isEqualToString:@"input"];
  NSArray<NSString *> *const keys = DEMCPPortKeys(ports, isInput ? @"In" : @"Out");
  NSDictionary<NSString *, NSString *> *const libraryDescriptions = isInput
    ? _libraryPortDescriptions(info.inputPortNames, info.inputPortDescriptions)
    : _libraryPortDescriptions(info.outputPortNames, info.outputPortDescriptions);
  const auto &layerTagNames = diamond::engine::layerPortUniqueNamesMap().left;
  return [ports mapObjects:^id _Nullable(DEPortModel *port, NSUInteger index, BOOL *stop) {
    NSString *const type = DEMCPTypeName(port.typeInfo);
    // Hidden ports are implementation details; Script and Data File are patch source, not values.
    if (port.editorData.hidden || !type) {
      return nil;
    }
    NSDictionary<NSString *, id> *const documented =
      [docs portWithDirection:direction
                         name:port.name ?: @""
                          tag:[NSString stringWithFormat:@"%llu", port.tag]
                    prototype:info.prototype];
    NSMutableDictionary<NSString *, id> *const entry = [NSMutableDictionary dictionary];
    entry[@"name"] = keys[index];
    entry[@"type"] = type;
    if (id const defaultValue = [encoder JSONForValue:port.defaultValue port:port]) {
      entry[@"default"] = defaultValue;
    }
    if (DEValue *const minimum = port.typeInfo.minimumValue) {
      entry[@"min"] = [encoder JSONForValue:minimum port:port];
    }
    if (DEValue *const maximum = port.typeInfo.maximumValue) {
      entry[@"max"] = [encoder JSONForValue:maximum port:port];
    }
    if (port.editorData.enumOptions.count > 0) {
      entry[@"options"] = port.editorData.enumOptions;
    }
    // A built-in layer's port tags pair a Virtual Sublayer protocol with its children's ports. A component's tags are
    // internal except Enable, which ties a layer component's Enable input to its layer's.
    const BOOL isEnable = port.tag == static_cast<DEIdentifier>(diamond::engine::LayerPorts::LayerPortTag::Enable);
    if (info.type == DEPatchTypeLayer && (isBuiltin || isEnable)) {
      const auto tagName = layerTagNames.find(static_cast<diamond::engine::LayerPorts::LayerPortTag>(port.tag));
      if (tagName != layerTagNames.end()) {
        entry[@"tag"] = diamond::toNSString(tagName->second);
      }
    }
    if ([variableIndexes containsIndex:index]) {
      entry[@"variable"] = @YES;
    }
    if ([expandableIndexes containsIndex:index]) {
      entry[@"expandable"] = @YES;
    }
    if (isInput && !isBuiltin) {
      entry[@"loopBehavior"] = DEMCPLoopBehaviorLabel(port.loopBehavior);
    } else if (DESafeNumber(documented[@"loops"]).boolValue) {
      entry[@"loops"] = @YES;
    }
    NSString *const description = DESafeString(documented[@"description"]) ?: libraryDescriptions[port.name ?: @""];
    if (description.length > 0) {
      entry[@"description"] = description;
    }
    return entry;
  }];
}

/// The indexes of `ports` whose type differs in another type variant's `otherPorts`: the ports that follow a variable-type
/// patch's type. Ports are matched by tag, untagged ones by position; a port the other variant lacks does not follow.
static NSIndexSet *_differentlyTypedIndexes(NSArray<DEPortModel *> *ports, NSArray<DEPortModel *> *otherPorts)
{
  return [ports indexesOfObjectsPassingTest:^BOOL(DEPortModel *port, NSUInteger index, BOOL *stop) {
    DEPortModel *const other = port.tag != 0
      ? [otherPorts de_firstObjectPassingTest:^BOOL(DEPortModel *candidate, NSUInteger idx, BOOL *stopSearch) {
          return candidate.tag == port.tag;
        }]
      : (index < otherPorts.count && otherPorts[index].tag == 0 ? otherPorts[index] : nil);
    return other &&
      (other.typeInfo.type != port.typeInfo.type ||
       !DEValueSubtypesAreEqual(other.typeInfo.subtype, port.typeInfo.subtype));
  }];
}

/// The library's variants of `prototype` for every supported type other than the default variant's.
static NSArray<id<DEPatchMain>> *
_otherTypeVariants(DEPatchLibrary *library, NSString *prototype, DEPatchInstance *instance)
{
  const DEValueType defaultType = instance.typeVariant;
  const DEValueSubtype defaultSubtype = instance.subtypeVariant;
  return [[library supportedTypesForPatch:instance] map:^id _Nullable(DETypeInfo *typeInfo) {
    if (typeInfo.type == defaultType && DEValueSubtypesAreEqual(typeInfo.subtype, defaultSubtype)) {
      return nil;
    }
    return
      [library variantPatchForPrototype:prototype withPortType:typeInfo.type preferPortSubtype:typeInfo.subtype].main;
  }];
}

/// The indexes of the ports a patch with a variable port count repeats, in `instance`'s ports.
static NSIndexSet *_expandableIndexes(DEPatchInstance *instance, NSArray<DEPortModel *> *ports)
{
  NSArray<DEPortModel *> *const variantPorts = instance.variantPorts;
  return [ports indexesOfObjectsPassingTest:^BOOL(DEPortModel *port, NSUInteger index, BOOL *stop) {
    return [variantPorts containsObject:port];
  }];
}

static BOOL _wantsField(NSArray<NSString *> *_Nullable fields, NSString *field)
{
  return !fields || [fields containsObject:field];
}

static NSDictionary<NSString *, id> *_itemEntry(DEPatchLibraryMain *main,
                                                NSArray<NSString *> *_Nullable fields,
                                                DEPatchLibrary *library,
                                                DEMCPValueEncoder *encoder,
                                                DEMCPAgentDocs *docs)
{
  DEPatchLibraryInfo *const info = main.libraryInfo;
  NSString *const prototype = info.prototype;
  NSMutableDictionary<NSString *, id> *const entry = [@ {@"prototype" : prototype, @"name" : info.name} mutableCopy];
  NSDictionary<NSString *, id> *const documented = [docs entryForPrototype:prototype];
  if (_wantsField(fields, @"about")) {
    entry[@"about"] = _about(info, docs);
  }
  if (_wantsField(fields, @"description")) {
    NSString *const libraryDescription =
      info.details.length > 0 ? info.details : (info.about.length > 0 ? info.about : nil);
    entry[@"description"] = [docs textForKey:@"description" prototype:prototype] ?: libraryDescription;
  }
  if (_wantsField(fields, @"keywords")) {
    NSArray *const keywords = DESafeArray(documented[@"keywords"]);
    if (keywords.count > 0) {
      entry[@"keywords"] = keywords;
    }
  }
  for (NSString *field in @[ @"pseudocode", @"howItWorks", @"notes" ]) {
    if ([fields containsObject:field]) {
      entry[field] = [docs textForKey:field prototype:prototype];
    }
  }
  if ([fields containsObject:@"notes"]) {
    entry[@"portNotes"] =
      [docs textForKey:@"portNotes" prototype:prototype] ?: [docs textForKey:@"portsNotes" prototype:prototype];
  }
  if ([fields containsObject:@"examples"]) {
    NSArray *const examples = DESafeArray(documented[@"examples"]);
    if (examples.count > 0) {
      entry[@"examples"] = examples;
    }
  }
  if ([fields containsObject:@"code"]) {
    entry[@"javascript"] = DESafeString(DESafeDictionary(documented[@"javascript"])[@"code"]);
    entry[@"swift"] = DESafeString(DESafeDictionary(documented[@"swift"])[@"code"]);
  }
  if (!fields) {
    entry[@"kind"] = _kind(info);
    entry[@"source"] = info.pickerSource;
    entry[@"category"] = info.pickerCategory;
    if (info.availableInComponentsOnly) {
      entry[@"componentsOnly"] = @YES;
    }
    if ([info.tags containsObject:@"hidden"]) {
      entry[@"hidden"] = @YES;
    }
    if (info.platform.length > 0) {
      entry[@"platform"] = info.platform;
    }
    NSArray<NSString *> *const aliases = info.aliases.count > 0 ? info.aliases : DESafeArray(documented[@"aliases"]);
    if (aliases.count > 0) {
      entry[@"aliases"] = aliases;
    }
    if (info.hotkeys.count > 0) {
      entry[@"shortcut"] = [info shortcutString];
    }
    if (info.relatedPatches.count > 0) {
      entry[@"relatedPatches"] = info.relatedPatches;
    }
    if (info.relatedLayers.count > 0) {
      entry[@"relatedLayers"] = info.relatedLayers;
    }
  } else if (!_wantsField(fields, @"inputs") && !_wantsField(fields, @"outputs")) {
    return entry;
  }
  id<DEPatchMain> const patchMain = main.main;
  DELibraryInstance const libraryInstance = [main newUniqueInstance];
  DEPatchInstance *const instance = libraryInstance.instance;
  const BOOL isBuiltin = DESafeCastToClass(patchMain, DEBuiltin) != nil;
  NSMutableIndexSet *const variableInputs = [NSMutableIndexSet indexSet];
  NSMutableIndexSet *const variableOutputs = [NSMutableIndexSet indexSet];
  if (instance && [library canChangeTypeOfPatch:instance]) {
    NSMutableOrderedSet<NSString *> *const types = [NSMutableOrderedSet orderedSet];
    for (DETypeInfo *typeInfo in [library supportedTypesForPatch:instance]) {
      if (_isUnsupportedType(typeInfo)) {
        continue;
      }
      if (NSString *const name = DEMCPTypeName(typeInfo)) {
        [types addObject:name];
      }
    }
    entry[@"variableTypes"] = types.array;
    // What `add` creates without a `type`: this main is the picker's variant.
    entry[@"defaultType"] = DEMCPTypeName([DETypeInfo typeInfoWithType:instance.typeVariant
                                                               subtype:instance.subtypeVariant]);
    // The ports that follow the type: the ones the editor marks as carrying it, the one it treats as the variant port,
    // and every port whose type differs in another type variant.
    [variableInputs
      addIndexes:[instance.inputs indexesOfObjectsPassingTest:^BOOL(DEPortModel *port, NSUInteger idx, BOOL *stop) {
        return port.editorData.isVariant;
      }]];
    [variableOutputs
      addIndexes:[instance.outputs indexesOfObjectsPassingTest:^BOOL(DEPortModel *port, NSUInteger idx, BOOL *stop) {
        return port.editorData.isVariant;
      }]];
    if (DEPortModel *const variantPort = instance.modelVariantPort) {
      const NSUInteger inputIndex = [instance.inputs indexOfObjectIdenticalTo:variantPort];
      const NSUInteger outputIndex = [instance.outputs indexOfObjectIdenticalTo:variantPort];
      if (inputIndex != NSNotFound) {
        [variableInputs addIndex:inputIndex];
      }
      if (outputIndex != NSNotFound) {
        [variableOutputs addIndex:outputIndex];
      }
    }
    for (id<DEPatchMain> other in _otherTypeVariants(library, prototype, instance)) {
      [variableInputs addIndexes:_differentlyTypedIndexes(instance.inputs, other.inputs)];
      [variableOutputs addIndexes:_differentlyTypedIndexes(instance.outputs, other.outputs)];
    }
  }
  NSIndexSet *expandableInputs = [NSIndexSet indexSet];
  NSIndexSet *expandableOutputs = [NSIndexSet indexSet];
  if (instance.hasInputCountVariance) {
    expandableInputs = _expandableIndexes(instance, instance.inputs);
    entry[@"inputCount"] = @{
      @"min" : @(instance.editorData.inputCountMin ?: defaultPortCountMin),
      @"max" : @(instance.editorData.inputCountMax ?: defaultPortCountMax),
    };
  } else if (instance.hasOutputCountVariance) {
    expandableOutputs = _expandableIndexes(instance, instance.outputs);
    entry[@"outputCount"] = @{
      @"min" : @(instance.editorData.outputCountMin ?: defaultPortCountMin),
      @"max" : @(instance.editorData.outputCountMax ?: defaultPortCountMax),
    };
  }
  if (instance && info.type == DEPatchTypeLayer) {
    DEMCPLibraryMainLookup *const lookup = [[DEMCPLibraryMainLookup alloc]
      initWithComponentAndValues:DESafeCastToClass(libraryInstance.main, DEComponentAndValues)];
    if ([instance canContainChildLayers:lookup]) {
      entry[@"canHaveChildren"] = @YES;
    }
  }
  if (instance && _wantsField(fields, @"inputs")) {
    entry[@"inputs"] =
      _portEntries(instance.inputs, @"input", isBuiltin, variableInputs, expandableInputs, info, encoder, docs);
  }
  if (instance && _wantsField(fields, @"outputs")) {
    entry[@"outputs"] =
      _portEntries(instance.outputs, @"output", isBuiltin, variableOutputs, expandableOutputs, info, encoder, docs);
  }
  if (fields) {
    for (NSString *key in @[ @"variableTypes", @"defaultType", @"inputCount", @"outputCount", @"canHaveChildren" ]) {
      [entry removeObjectForKey:key];
    }
  }
  return entry;
}

@implementation DEMCPDescribeTool {
  DEDocumentController *_documentController;
  DEPatchLibrary *_patchLibrary;
  DEMCPAgentDocs *_Nullable _docs;
}

- (instancetype)initWithDocumentController:(DEDocumentController *)documentController
                              patchLibrary:(DEPatchLibrary *)patchLibrary
{
  self = [super init];
  if (self) {
    _documentController = documentController;
    _patchLibrary = patchLibrary;
  }
  return self;
}

- (NSString *)name
{
  return @"describe";
}

- (NSString *)toolDescription
{
  return @"Searches and describes the patches, layers, components and value types Origami offers.\n"
         @"\n"
         @"- No arguments: every built-in and installed-library item (iOS, Material, Component Store and others), one line each. `document` adds that document's components.\n"
         @"- `search`: items whose name, aliases, keywords or short description contain every word, best matches first. `source` and `category` narrow it as the patch picker does.\n"
         @"- `prototypes`: each one's description, ports, `variableTypes` and port counts.\n"
         @"- `fields`: only these parts, for `prototypes` or `search` results.\n"
         @"- `types: true`: the value types and how read and edit write each one.\n"
         @"\n"
         @"Reading the result: `variable` ports change type with setType; `expandable` ports repeat, and setPortCount adds more.";
}

- (NSDictionary<NSString *, id> *)inputSchema
{
  return @{
    @"type" : @"object",
    @"properties" : @ {
      @"document" : @ {
        @"type" : @"string",
        @"description" : @"Optional: a `document` id from list_documents, to include its own components."
      },
      @"prototypes" : @ {
        @"type" : @"array",
        @"items" : @ {@"type" : @"string"},
        @"description" : @"Prototypes to describe in detail."
      },
      @"fields" : @ {
        @"type" : @"array",
        @"items" : @ {@"type" : @"string", @"enum" : _fieldNames()},
        @"description" :
          @"Any of `about`, `keywords`, `pseudocode`, `description`, `inputs`, `outputs`, `howItWorks`, `notes`, `examples`, `code`. `pseudocode` helps choose between items; `howItWorks` has a patch's exact rules: limits, conversions and timing; `code` gives JavaScript and Swift equivalents."
      },
      @"search" : @ {
        @"type" : @"string",
        @"description" : @"Words to find in names, aliases, keywords and short descriptions; every word must match."
      },
      @"category" : @ {@"type" : @"string", @"description" : @"Only this picker category (Animation, Interaction, …)."},
      @"source" : @ {@"type" : @"string", @"description" : @"Only this library (Origami, iOS, Material, …)."},
      @"types" : @ {@"type" : @"boolean", @"description" : @"List the value types instead."},
    },
    @"required" : @[],
  };
}

- (void)resultForArguments:(NSDictionary<NSString *, id> *)arguments completion:(DEMCPToolCompletion)completion
{
  NSString *const sessionIdentifier = DESafeString(arguments[@"document"]);
  DEDocument *const document = sessionIdentifier
    ? DESafeCastToClass([_documentController.documentRegistry documentForSessionIdentifier:sessionIdentifier],
                        DEDocument)
    : nil;
  if (sessionIdentifier && !document) {
    DESafeCallBlock(
      completion,
      [DEMCPToolResult errorWithMessage:[NSString stringWithFormat:@"Unknown document: %@. Call list_documents "
                                                                   @"for the open documents.",
                                                                   sessionIdentifier]]);
    return;
  }
  if (!_docs) {
    _docs = [DEMCPAgentDocs bundledDocs];
  }
  NSDictionary<NSString *, id> *const described =
    [[self class] describeWithArguments:arguments
                           patchLibrary:_patchLibrary
                        modelController:document.modelController
                                   docs:_docs ?: [[DEMCPAgentDocs alloc] initWithEntries:@{}]];
  if (NSString *const error = DESafeString(described[@"error"])) {
    DESafeCallBlock(completion, [DEMCPToolResult errorWithMessage:error]);
    return;
  }
  DESafeCallBlock(completion, [DEMCPToolResult successWithJSONObject:described]);
}

+ (NSDictionary<NSString *, id> *)describeWithArguments:(NSDictionary<NSString *, id> *)arguments
                                           patchLibrary:(DEPatchLibrary *)patchLibrary
                                        modelController:(nullable DEModelController *)modelController
                                                   docs:(DEMCPAgentDocs *)docs
{
  DEReportMustFixIfNotMainThread();
  NSString *const fieldList = [_fieldNames() componentsJoinedByString:@", "];
  if (arguments[@"detail"]) {
    return @{@"error" : [NSString stringWithFormat:@"`detail` was replaced by `fields`: %@.", fieldList]};
  }
  NSArray<NSString *> *const fields = DESafeArray(arguments[@"fields"]);
  if (arguments[@"fields"] && !fields) {
    return @{@"error" : [NSString stringWithFormat:@"`fields` is an array: %@.", fieldList]};
  }
  for (id field in fields) {
    if (!DESafeCastToClass(field, NSString) || ![_fieldNames() containsObject:field]) {
      return @{@"error" : [NSString stringWithFormat:@"Unknown field: %@. Fields: %@.", field, fieldList]};
    }
  }
  if (DESafeNumber(arguments[@"types"]).boolValue) {
    return @{@"types" : _typeCatalog()};
  }
  DEMCPValueEncoder *const encoder =
    [[DEMCPValueEncoder alloc] initWithIdentifierRegistry:[DECompactIdentifierRegistry newWithEntries:@[]]
                                         resourceRegistry:[DECompactIdentifierRegistry newWithEntries:@[]]
                                          resourceManager:nil];
  NSArray *const prototypes = DESafeArray(arguments[@"prototypes"]);
  if (!prototypes) {
    NSString *const category = DESafeString(arguments[@"category"]);
    NSString *const source = DESafeString(arguments[@"source"]);
    NSArray<DEPatchLibraryMain *> *const mains =
      [_searchMains(_libraryMains(patchLibrary, modelController, @""), DESafeString(arguments[@"search"]) ?: @"", docs)
        filter:^BOOL(DEPatchLibraryMain *main) {
          return (!category || [main.libraryInfo.pickerCategory isEqualToString:category]) &&
            (!source || [main.libraryInfo.pickerSource isEqualToString:source]);
        }];
    return @{
      @"items" : [mains map:^id(DEPatchLibraryMain *main) {
        return fields ? _itemEntry(main, fields, patchLibrary, encoder, docs) : _listEntry(main, docs);
      }]
    };
  }

  NSMutableDictionary<NSString *, DEPatchLibraryMain *> *const byPrototype = [NSMutableDictionary dictionary];
  for (DEPatchLibraryMain *main in _libraryMains(patchLibrary, modelController, @"")) {
    if (!byPrototype[main.libraryInfo.prototype]) {
      byPrototype[main.libraryInfo.prototype] = main;
    }
  }
  // What the picker never offers (deprecated items, for one) can still be in documents, so describe it too.
  for (id prototype in prototypes) {
    NSString *const string = DESafeString(prototype);
    if (string && !byPrototype[string] && !_isUnsupportedPrototype(string)) {
      byPrototype[string] = [patchLibrary pickerMainForPrototype:string];
    }
  }
  NSArray *const unknown = [prototypes filter:^BOOL(id prototype) {
    NSString *const string = DESafeString(prototype);
    return !string || !byPrototype[string];
  }];
  if (unknown.count > 0) {
    return @{
      @"error" : [NSString stringWithFormat:@"Not in the patch library: %@. Call describe without "
                                            @"`prototypes` for the list.",
                                            [unknown componentsJoinedByString:@", "]]
    };
  }
  return @{
    @"items" : [prototypes map:^id _Nullable(NSString *prototype) {
      DEPatchLibraryMain *const main = byPrototype[prototype];
      return main ? _itemEntry(main, fields, patchLibrary, encoder, docs) : nil;
    }]
  };
}

@end

NS_ASSUME_NONNULL_END
