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

#import "DEPatchLibrary.h"

#import <Common/DPlatforms.h>
#import <ComponentLibraryModel/DESystemInfoModel.h>
#import <ComponentLibraryModel/DESystemSemanticVersionModel+Mutations.h>
#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DEKeyboardHelper.h>
#import <EditorLib/DEModelController.h>
#import <EditorLib/DEPatchLibraryInfo.h>
#import <EditorLib/DEPatchLibraryMain.h>
#import <EditorLib/DESharedPatchLibrary.h>
#import <EditorLib/DESystemLookup.h>
#import <EngineBridge/DEBuiltinLibrary.h>
#import <Log/DLog.h>
#import <Model/DComponentReference.h>
#import <Model/DComponentReference+Utils.h>
#import <Model/DECommonPatches.h>
#import <Model/DEComposition.h>
#import <Model/DEPatchAndValuesModel.h>
#import <Model/DEPatchAndValuesModel+Mutations.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchInstance+TypeVariance.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPatchModel+Utils.h>
#import <Model/DEPatchNameLookupInfo.h>
#import <Model/DEPatchPrototypeNameLookup.h>
#import <Model/DEPortModel.h>
#import <Model/DETypeInfo+Factories.h>
#import <Model/DEValue.h>
#import <DiamondPreferences/DEPreferences.h>
#import <Utils/NSArray+DAdditions.h>
#import <Utils/NSDictionary+DAdditions.h>
#import <Utils/NSSet+DAdditions.h>

// Ranking of matches for patch search. Items higher up in the list (lower numbers other than 0)
// will be ranked higher.
typedef NS_ENUM(NSUInteger, DEPatchLibrarySearchMatch) {
  DEPatchLibrarySearchMatchNone = 0,
  DEPatchLibrarySearchMatchPatchNameExact = 1,
  DEPatchLibrarySearchMatchPatchNameStartsWith,
  DEPatchLibrarySearchMatchPatchNameContains,
  DEPatchLibrarySearchMatchAliasExact,
  DEPatchLibrarySearchMatchAliasStartsWith,
  DEPatchLibrarySearchMatchAliasContains,
  DEPatchLibrarySearchMatchCategoryExact,
  DEPatchLibrarySearchMatchCategoryStartsWith,
  DEPatchLibrarySearchMatchCategoryContains,
  DEPatchLibrarySearchMatchSourceExact,
  DEPatchLibrarySearchMatchSourceStartsWith,
  DEPatchLibrarySearchMatchSourceContains,
};

// Notification whenever a patch library is updated. The object will be the patch library that was updated.
NSString *const DEPatchLibraryUpdatedNotification = @"com.facebook.Diamond.PatchLibraryUpdated";

@implementation DEPatchLibrary {
  NSDictionary<NSString *, NSArray<DEPatchLibraryMain *> *> *_builtinLibraryMains;
  NSDictionary<NSString *, DEPatchLibraryMain *> *_externalLibraryMains;

  /*
   This contains documentation and stuff for builtin patches, sorted by prototype. When a matching patch is
   registered we use this to fill in the LibraryInfo. This might be nil in Viewer or other places the plist
   isn't shipped, but that is fine because we don't show patch docs in those contexts.
   */
  NSDictionary<NSString *, NSDictionary *> *_metadataByPrototype;
  // Allows us to override internal docs for certain patches
  NSDictionary<NSString *, NSDictionary *> *_internalMetadataByPrototype;

  NSDictionary<NSString *, DESystemInfoModel *> *_systemInfoByPatchPrototype;

  DEPatchPrototypeNameLookup *_lookup;
  DESystemLookup *_systemLookup;
  NSMutableDictionary<NSString *, DIdentifierDictionary<DEValue *> *> *_defaultOverrides;

  NSUInteger _registerLibraryPatchGroupCount;

  NSDictionary<NSString *, NSSet<NSNumber *> *> *_prototypeToLibrarySource;

  BOOL _registeredBuiltins;
}

+ (instancetype)sharedLibrary
{
  static DEPatchLibrary *shared;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    shared = [[self alloc] initAndLoadBuiltins:NO];
  });
  return shared;
}

- (instancetype)initAndLoadBuiltins:(BOOL)loadBuiltins
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _prototypeToLibrarySource = @{};
  _builtinLibraryMains = [NSDictionary dictionary];
  _externalLibraryMains = [NSDictionary dictionary];
  _defaultOverrides = [NSMutableDictionary dictionary];

  NSURL *metadataURL = [[NSBundle mainBundle] URLForResource:@"patches" withExtension:@"plist"];

  _metadataByPrototype = [NSDictionary dictionaryWithContentsOfURL:metadataURL];

  if (loadBuiltins) {
    [self registerBuiltinsIfNeeded];
  }

  return self;
}

- (void)registerBuiltinsIfNeeded
{
  if (_registeredBuiltins) {
    return;
  }
  _registeredBuiltins = YES;
  [self registerLibraryPatchGroup:^{
    [self _registerBuiltinPatches];
  }];
}

- (void)_registerBuiltinPatches
{
  DEPatchLibrarySource *builtinSource = [[DESharedPatchLibrary sharedLibrary] builtinSource];
  for (DEBuiltin *builtin in [DEBuiltinLibrary sharedLibrary].builtinMains) {
    DIdentifierDictionary<DEValue *> *instanceOverrides = _defaultOverrides[builtin.prototype];

    /*
     Some mains are registered multiple times with different special behaviors. Later this triggers a slightly different behavior
     when picking from the library, like choosing a file first. This helper block makes it easy to do that.
     */
    auto registerWithMetadata = ^(NSDictionary *metadata, DEPatchLibraryInfoSpecialBehavior specialBehavior) {
      DEPatchLibraryInfo *libraryInfo = [DEPatchLibraryInfo infoForPatch:builtin
                                                                metadata:metadata
                                                              fromSource:builtinSource
                                                         specialBehavior:specialBehavior];
      DEPatchLibraryMain *libraryMain = [[DEPatchLibraryMain alloc] initWithBuiltin:builtin
                                                             instanceOverrideValues:instanceOverrides
                                                                        libraryInfo:libraryInfo];
      [self registerLibraryMain:libraryMain system:nil];
    };

    if ([builtin.prototype isEqualToString:DEPatchPrototypeImageLayer]) {
      registerWithMetadata([self _metadataForPrototype:builtin.prototype name:@"Image File"],
                           DEPatchLibraryInfoSpecialBehavior::ChooseImageFile);

      registerWithMetadata([self _metadataForPrototype:@"fake_builtin.layer.liveImage" name:@"Live Image"],
                           DEPatchLibraryInfoSpecialBehavior::ChooseLiveImageFile);

      registerWithMetadata([self _metadataForPrototype:@"fake_builtin.layer.emptyImage" name:@"Image Layer"],
                           DEPatchLibraryInfoSpecialBehavior::None);
    } else if ([builtin.prototype isEqualTo:DEPatchPrototypeVideoLayer]) {
      registerWithMetadata([self _metadataForPrototype:builtin.prototype name:@"Video File"],
                           DEPatchLibraryInfoSpecialBehavior::ChooseVideoFile);

      registerWithMetadata([self _metadataForPrototype:@"fake_builtin.layer.emptyVideo" name:@"Video Layer"],
                           DEPatchLibraryInfoSpecialBehavior::None);
    } else {
      // The normal case
      // TODO(ROB): BE able to inject internal stuff here
      registerWithMetadata([self _metadataForPrototype:builtin.prototype name:nil],
                           DEPatchLibraryInfoSpecialBehavior::None);
    }
  }
}

- (DEPatchLibraryMain *)registerLibraryMainAndOverrideInstanceValues:(DEPatchLibraryMain *)main
                                                              system:(DESystemInfoModel *)system
                                                              source:(DEPatchLibrarySource *)source
{
  DIdentifierDictionary<DEValue *> *instanceOverrides = _defaultOverrides[main.main.prototype];
  NSDictionary *metadata = [self _metadataForPrototype:main.main.prototype];
  DEPatchLibraryMain *result;
  if (source.type == DEPatchLibrarySourceTypeCore && metadata.count > 0) {
    result =
      [main copyByAddingOverrideValues:instanceOverrides
                           libraryInfo:[DEPatchLibraryInfo infoForPatch:main.main
                                                               metadata:metadata
                                                             fromSource:source
                                                        specialBehavior:DEPatchLibraryInfoSpecialBehavior::None]];
  } else {
    result = [main copyByAddingOverrideValues:instanceOverrides];
  }
  [self registerLibraryMain:result system:system];
  return result;
}

- (void)registerLibraryMain:(DEPatchLibraryMain *)libraryMain system:(DESystemInfoModel *)system
{
  DEReportMustFixIfNotMainThread();

  NSString *prototype = libraryMain.libraryInfo.prototype;
  if (prototype.length == 0) {
    // Some users have these in their library. Not sure how they got there, but we can't support this component
    return;
  }

  DEPatchLibrarySource *source = libraryMain.libraryInfo.source;

  BOOL systemDidUpdate = NO;

  if (system) {
    DESystemInfoModel *oldSystem = _systemInfoByPatchPrototype[prototype];
    if (oldSystem) {
      if ([oldSystem compareSystemInfoVersion:system] == NSOrderedAscending) {
        systemDidUpdate = YES;
        DLogDebug(@"Origami System %@ (%@) version %@ has been replaced by version %@",
                  system.name,
                  prototype,
                  [oldSystem.semanticVersion toString],
                  [system.semanticVersion toString]);
      } else {
        DEReportWarning(@"Attempting to load an old version of an Origami System %@ %@ (%@), and current version is %@",
                        system.name,
                        prototype,
                        [system.semanticVersion toString],
                        [oldSystem.semanticVersion toString]);
      }
    } else {
      systemDidUpdate = YES;
    }
  }

  id<DEPatchMain> main = libraryMain.main;
  if ([main isKindOfClass:[DEBuiltin class]]) {
    NSMutableDictionary<NSString *, NSArray<DEPatchLibraryMain *> *> *newDictionary =
      [NSMutableDictionary dictionaryWithDictionary:_builtinLibraryMains];
    NSArray<DEPatchLibraryMain *> *oldEntry = newDictionary[prototype] ?: @[];
    NSMutableArray<DEPatchLibraryMain *> *newEntry = [NSMutableArray arrayWithArray:oldEntry];
    [newEntry insertObject:libraryMain atIndex:0];
    newDictionary[prototype] = [newEntry copy];
    _builtinLibraryMains = [newDictionary copy];
  } else {
    NSMutableDictionary<NSString *, DEPatchLibraryMain *> *newDictionary =
      [NSMutableDictionary dictionaryWithDictionary:_externalLibraryMains];
    DEPatchLibraryMain *oldMain = newDictionary[prototype];

    if (oldMain == nil || system == nil || systemDidUpdate) {
      // Only update if there is no mains of this prototype, or
      // it's not part of a system, or
      // if it's part of the system, this component is more up to date based on system version
      newDictionary[prototype] = libraryMain;
      _externalLibraryMains = [newDictionary copy];
    }
  }

  if (systemDidUpdate) {
    NSMutableDictionary *mutableSystemMap = [(_systemInfoByPatchPrototype ?: [NSDictionary dictionary]) mutableCopy];
    mutableSystemMap[prototype] = system;
    _systemInfoByPatchPrototype = mutableSystemMap;
  }

  NSSet<NSNumber *> *librarySourceSet = _prototypeToLibrarySource[prototype] ?: [NSSet set];

  librarySourceSet = [librarySourceSet setByAddingObject:@(source.type)];
  _prototypeToLibrarySource = [_prototypeToLibrarySource dictionaryByAddingDictionary:@{prototype : librarySourceSet}];

  [self invalidateLookups];

  if (_registerLibraryPatchGroupCount == 0) {
    [self noteUpdated];
  }
}

- (void)unregisterExternalLibraryMainWithSystemIdentifier:(NSString *const)systemIdentifier
{
  if (systemIdentifier.length == 0) {
    return;
  }
  NSString *prefix = [NSString stringWithFormat:@"%@.", systemIdentifier];
  _externalLibraryMains = [_externalLibraryMains
    mapObjects:^DEPatchLibraryMain *(NSString *key, DEPatchLibraryMain *value, __unused BOOL *stop) {
      return ![key hasPrefix:prefix] ? value : nil;
    }];
  [self invalidateLookups];
  [self noteUpdated];
}

- (void)_startRegisterLibraryPatchGroup
{
  _registerLibraryPatchGroupCount++;
  DEReportMustFixIfNot(_registerLibraryPatchGroupCount, @"Trying to start registerLibraryPatchGroup within another.");
}

- (void)_endRegisterLibraryPatchGroup
{
  DEReportMustFixIfNot(_registerLibraryPatchGroupCount > 0,
                       @"Trying to end registerLibraryPatchGroup without starting.");
  _registerLibraryPatchGroupCount--;
}

- (void)registerLibraryPatchGroup:(void (^)(void))block
{
  if (block) {
    [self _startRegisterLibraryPatchGroup];
    block();
    [self _endRegisterLibraryPatchGroup];
    [self noteUpdated];
  }
}

- (NSDictionary *)_metadataForPrototype:(NSString *)prototype
{
  return [self _metadataForPrototype:prototype name:nil overrideName:NO];
}

- (NSDictionary *)_metadataForPrototype:(NSString *)prototype name:(nullable NSString *)name
{
  return [self _metadataForPrototype:prototype name:name overrideName:YES];
}

- (NSDictionary *)_metadataForPrototype:(NSString *)prototype
                                   name:(nullable NSString *)name
                           overrideName:(BOOL)overrideName
{
  // If there are any prototypes that changed and you want to be able to look
  // up the stored metadata using the old prototype, then add it here.
  // NOTE: For example, if you migrated a bundled component to a builtin with
  // a new prototype, then you can add that new one mapped to the old one.
  auto *const prototypeRemap = @{
    @"origami.LoopSum2" : @"origami.LoopSum",
  };
  if (NSString *const remappedPrototype = prototypeRemap[prototype]) {
    prototype = remappedPrototype;
  }

  // If this is an internal build we will first try to load internal versions of the docs so abstract
  // into a helper here so we can fallback in case we ARE internal but don't have an overridden doc
  const auto findMetadataForPrototype =
    [](NSDictionary<NSString *, id> * source, NSString * prototype) -> NSDictionary *_Nullable
  {
    NSDictionary *result = nil;
    if (prototype) {
      result = source[prototype];
      if (!result) {
        result = source[[@"builtin." stringByAppendingString:prototype]];
      }
      if (!result) {
        result = source[[@"origami." stringByAppendingString:prototype]];
      }
      if (!result) {
        result = source[[@"fb." stringByAppendingString:prototype]];
      }
    }
    return result;
  };

  NSDictionary *patchMetadata;
  // If we didn't find this from an internal source try to load the default metadata now
  if (!patchMetadata) {
    patchMetadata = findMetadataForPrototype(_metadataByPrototype, prototype);
  }
  NSMutableDictionary *mutableMetadata = [patchMetadata mutableCopy] ?: [NSMutableDictionary new];
  // We don't rely on the names from the metadataByPrototype, so we always override it, if overrideName is YES. If the name passed in is nil, it is important the returned dictionary doesn't contain @"name"
  if (overrideName) {
    mutableMetadata[@"name"] = name;
  }
  return mutableMetadata;
}

- (void)addOverrideValue:(DEValue *)value forPatchPrototype:(NSString *)prototype portTag:(DEIdentifier)portTag
{
  DIdentifierMutableDictionary<DEValue *> *prototypeOverrides =
    [DIdentifierMutableDictionary mutableCopyOf:_defaultOverrides[prototype]];
  if ([prototypeOverrides[portTag] isEqualTo:value]) {
    return; // Already added. Nothing to do
  }
  prototypeOverrides[portTag] = value;

  _defaultOverrides[prototype] = prototypeOverrides.immutableCopy;

  // Update any components already registered

  if (_builtinLibraryMains[prototype]) {
    NSMutableDictionary<NSString *, NSArray<DEPatchLibraryMain *> *> *dict =
      [NSMutableDictionary dictionaryWithDictionary:_builtinLibraryMains];
    dict[prototype] = [_builtinLibraryMains[prototype] map:^(DEPatchLibraryMain *m) {
      return [m copyByAddingOverrideValues:prototypeOverrides.immutableCopy];
    }];
    _builtinLibraryMains = [dict copy];
  } else if (_externalLibraryMains[prototype]) {
    NSMutableDictionary<NSString *, DEPatchLibraryMain *> *dict =
      [NSMutableDictionary dictionaryWithDictionary:_externalLibraryMains];
    DEPatchLibraryMain *m = dict[prototype];
    dict[prototype] = [m copyByAddingOverrideValues:prototypeOverrides.immutableCopy];
    _externalLibraryMains = [dict copy];
  }
}

- (NSArray<DEPatchLibraryMain *> *)_filterAllLibraryMains:(BOOL (^)(DEPatchLibraryMain *))filterBlock
{
  NSMutableArray *array = [NSMutableArray array];

  [self _enumerateAllLibraryMains:^(DEPatchLibraryMain *main, BOOL *stop) {
    if (filterBlock(main)) {
      [array addObject:main];
    }
  }];

  return [array copy];
}

- (NSArray<DEPatchLibraryMain *> *)_getAllLibraryMains
{
  NSMutableArray<DEPatchLibraryMain *> *mains = [NSMutableArray array];
  [self _enumerateAllLibraryMains:^(DEPatchLibraryMain *m, BOOL *stop) {
    [mains addObject:m];
  }];

  return mains;
}

- (void)_enumerateAllLibraryMains:(void (^)(DEPatchLibraryMain *libraryMain, BOOL *stop))enumerateBlock
{
  BOOL stop = NO;

  for (NSArray<DEPatchLibraryMain *> *mains in _builtinLibraryMains.objectEnumerator) {
    for (DEPatchLibraryMain *m in mains) {
      enumerateBlock(m, &stop);
      if (stop) {
        return;
      }
    }
  }

  for (DEPatchLibraryMain *m in _externalLibraryMains.objectEnumerator) {
    enumerateBlock(m, &stop);
    if (stop) {
      return;
    }
  }
}

- (void)invalidateLookups
{
  DEReportMustFixIfNotMainThread();
  _lookup = nil;
  _systemLookup = nil;
}

- (DEPatchPrototypeNameLookup *)prototypeNameLookup
{
  DEReportMustFixIfNotMainThread();
  if (!_lookup) {
    NSDictionary<NSString *, NSArray<DEPatchNameLookupInfo *> *> *builtinLookup =
      [_builtinLibraryMains mapObjects:^(NSString *key, NSArray<DEPatchLibraryMain *> *mains, BOOL *stop) {
        return [mains map:^(DEPatchLibraryMain *obj) {
          DETypeInfo *typeInfo = [DETypeInfo typeInfoWithType:obj.libraryInfo.variantType
                                                      subtype:obj.libraryInfo.variantSubType];
          return [[DEPatchNameLookupInfo alloc] initWithName:obj.libraryInfo.name
                                                   prototype:obj.libraryInfo.prototype
                                                    typeInfo:typeInfo];
        }];
      }];

    NSDictionary<NSString *, NSArray<DEPatchNameLookupInfo *> *> *externalLookup =
      [_externalLibraryMains mapObjects:^(NSString *key, DEPatchLibraryMain *obj, BOOL *stop) {
        DETypeInfo *typeInfo = [DETypeInfo typeInfoWithType:obj.libraryInfo.variantType
                                                    subtype:obj.libraryInfo.variantSubType];
        return @[ [[DEPatchNameLookupInfo alloc] initWithName:obj.libraryInfo.name
                                                    prototype:obj.libraryInfo.prototype
                                                     typeInfo:typeInfo] ];
      }];

    _lookup =
      [DEPatchPrototypeNameLookup lookupWithDictionary:[builtinLookup dictionaryByAddingDictionary:externalLookup]];
  }

  return _lookup;
}

- (DESystemLookup *)systemLookup
{
  DEReportMustFixIfNotMainThread();
  if (!_systemLookup) {
    _systemLookup = [DESystemLookup lookupWithSystemInfoModelsByPrototype:_systemInfoByPatchPrototype];
  }
  return _systemLookup;
}

#pragma mark - DEVectorPatchLookup

- (nullable DEPatchInstance *)vectorPatchForValueType:(DEValueType)type subtype:(DEValueSubtype)subtype
{
  // We use the type to know which prototype to filter patches on to find patches with the corresponding number of components.
  NSArray<DEPatchLibraryMain *> *vectorPatches;
  if (type == DEValueType::VEC2 || type == DEValueType::DIMENSION_VEC2) {
    vectorPatches = [self mainsWithPrototype:DEPatchPrototypePoint];
  } else if (type == DEValueType::VEC3) {
    vectorPatches = [self mainsWithPrototype:DEPatchPrototypePoint3D];
  } else if (type == DEValueType::VEC4) {
    vectorPatches = [self mainsWithPrototype:DEPatchPrototypeVec4];
  } else if (type == DEValueType::SPACING_VEC2) {
    vectorPatches = [self mainsWithPrototype:DEPatchPrototypeSpacing];
  } else {
    DEReportWarning(@"(%hhu) Is not a valid vector type", type);
    return nil;
  }

  // Then, since we are getting float vector patches, we know that they can only have float subtypes, so all
  // the patches we have from above are already matching the type and we will try to find one that best matches
  // the subtype if possible, falling back to any if none match the subtype.
  NSArray *filteredVectorPatches = [vectorPatches filter:^BOOL(DEPatchLibraryMain *vectorMain) {
    return vectorMain.libraryInfo.variantSubType.floatSubtype == subtype.floatSubtype;
  }];
  if (filteredVectorPatches.count) {
    vectorPatches = filteredVectorPatches;
  }

  return [vectorPatches.firstObject newUniqueInstance].instance;
}

- (DEPatchLibraryMain *)patchForHotkey:(NSString *)hotkey
                      withModifierMask:(NSEventModifierFlags)modifierMask
                                  port:(DEPortModel *)port
{
  if (!port) {
    return [self _patchForHotkey:hotkey
                withModifierMask:modifierMask
                      useVariant:NO
                    withPortType:DEValueType::FLOAT
                     portSubtype:(DEValueSubtype) {.floatSubtype = DEValueSubtypeFloat::Generic}];
  }
  return [self _patchForHotkey:hotkey
              withModifierMask:modifierMask
                    useVariant:YES
                  withPortType:port.typeInfo.type
                   portSubtype:port.typeInfo.subtype];
}

- (DEPatchLibraryMain *)_patchForHotkey:(NSString *)string
                       withModifierMask:(NSEventModifierFlags)modifierMask
                             useVariant:(BOOL)useVariant
                           withPortType:(DEValueType)portType
                            portSubtype:(DEValueSubtype)portSubtype
{
  if (string.length != 1) {
    return nil;
  }

  if (!DEPreferences.safeKeyboardShortcut) {
    /*
      The hotkeys for patches shortcut has option flag. When we don't have safe keyboard shortcuts on,
      users want to be able to trigger shortcuts without holding option key.
      For example, usually inserting a splitter patch would be option+X, but if we don't want to have safe keyboard shortcuts.
      Then splitter would be inserted by simply pressing X instead of option+X no longer does anything. So for this to work we basically
      want to fake the modifier by flipping the option flag to achieve the reverse of when safe keyboard shortcut is off
     */
    modifierMask ^= NSEventModifierFlagOption;
  }

  NSString *shortcutKeyString = [DEKeyboardHelper stringFromKeyString:string modifier:modifierMask];

  // Grab all patch mains with the given hotkey.
  NSArray<DEPatchLibraryMain *> *mains = [self _filterAllLibraryMains:^BOOL(DEPatchLibraryMain *main) {
    for (NSString *hotkey in main.libraryInfo.hotkeys) {
      if ([shortcutKeyString isEqualToString:hotkey]) {
        return YES;
      }
    }
    return NO;
  }];

  // Find the preferred one based on standard ranking.
  return [self _preferredMain:mains useVariant:useVariant mustMatchType:NO portType:portType portSubtype:portSubtype];
}

- (NSArray<DEPatchLibraryMain *> *)patchInfosForSearch:(NSString *)searchText
                                              withType:(DEPatchType)type
                                              platform:(NSString *)platform
                                                  port:(DEPortModel *)port
                                            showHidden:(BOOL)showHidden
                                       modelController:(DEModelController *)modelController
{
  // In most cases it's ok to assume we are inserting in the root, `insertingInComponent` param is only used to filter
  // patches depending on current container.
  return [self patchInfosForSearch:searchText
                          withType:type
                          platform:platform
                              port:port
                        showHidden:showHidden
                   modelController:modelController
              insertingInComponent:NO];
}

- (NSArray<DEPatchLibraryMain *> *)patchInfosForSearch:(NSString *)searchText
                                              withType:(DEPatchType)type
                                              platform:(NSString *)platform
                                                  port:(DEPortModel *)port
                                            showHidden:(BOOL)showHidden
                                       modelController:(DEModelController *)modelController
                                  insertingInComponent:(BOOL)insertingInComponent
{
  NSArray<DEPatchLibraryMain *> *documentComponentsLibraryMains =
    [modelController.composition.documentComponents map:^DEPatchLibraryMain *(DEComponent *obj) {
      DEComponentAndValues *component = [modelController documentComponentAndValuesForPrototype:obj.prototype];
      return [[DEPatchLibraryMain alloc] initWithDocumentComponent:component];
    }].allObjects
    ?: @[];

  NSArray *allLibraryMains = [self _getAllLibraryMains];
  NSArray<DEPatchLibraryMain *> *allMains =
    [documentComponentsLibraryMains arrayByAddingObjectsFromArray:allLibraryMains];

  // Strip trailing/leading spaces so that "Text " would still match "Trim Text".
  searchText = [searchText stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];

  // Lowercase the search string to simplify comparison. "Text" should match "text".
  searchText = [searchText localizedLowercaseString];

  // We sort results differently based on whether this is a search or wanting to return all results.
  BOOL shouldReturnAllInfos = searchText.length == 0;

  // Store a map from info identifier to its search rank so that we can compute it to know if it matches
  // at all and then use it later to order results.
  NSMutableDictionary<NSNumber *, NSNumber *> *searchMatches = [NSMutableDictionary new];

  // Lookup platform type from platform
  NSString *deviceType = DDeviceTypeForPlatform(platform);

  BOOL (^filter)(DEPatchLibraryInfo *) = ^(DEPatchLibraryInfo *info) {
    // Only infos of the specified type.
    if (info.type != type) {
      return NO;
    }

    if (info.isEphemeral) {
      return NO;
    }

    if ([info.tags containsObject:@"deprecated"]) {
      return NO;
    }

    BOOL const isExternalizedJavaScriptPatch = [info.prototype isEqualToString:DEPatchPrototypeJavascript];
    if ([info.tags containsObject:@"internal_dev"] && !isExternalizedJavaScriptPatch) {
      return NO;
    }

    if ([info isVirtualLayer]) {
      return NO;
    }

    if (!showHidden && [info.tags containsObject:@"hidden"]) {
      return NO;
    }

    const BOOL isDocumentComponent = [info.pickerSource isEqualToString:DEPatchLibraryLocalComponentSourceName];
    const BOOL supportsAnyPlatform = [info.platform isEqualToString:DRPlatformAny];
    if (!showHidden && !isDocumentComponent && !supportsAnyPlatform &&
        ((info.platform.length > 0 && platform.length > 0 && ![platform isEqualToString:info.platform]) ||
         (info.deviceType.length > 0 && deviceType.length > 0 && ![deviceType isEqualToString:info.deviceType]))) {
      return NO;
    }

    if (!insertingInComponent && info.availableInComponentsOnly) {
      return NO;
    }

    return YES;
  };
  NSArray<DEPatchLibraryMain *> *matches = [allMains map:^DEPatchLibraryMain *(DEPatchLibraryMain *main) {
    if (!filter(main.libraryInfo)) {
      return nil;
    }

    if (!shouldReturnAllInfos) {
      // If we want to search, then filter results down to only ones that match.
      DEPatchLibrarySearchMatch match = [self _matchInfo:main.libraryInfo forSearchText:searchText];
      if (!match) {
        return nil;
      }

      // Store match result so we can reuse for sorting.
      searchMatches[@(main.libraryInfo.identifier)] = @(match);
    }

    return main;
  }];

  // We need to deduplicate similar patches that are just type variants of each other. Generate a unique
  // key by combining the prototype and the patch name. This way, type variant patches with the same name,
  // like Splitter, will go in the same bucket and only show one result, but type variant patches with
  // different names, like Point and Size, will go in different buckets and both show up.
  NSDictionary<NSString *, NSArray<DEPatchLibraryMain *> *> *matchesByUniqueKey =
    [matches groupBy:^NSString *(DEPatchLibraryMain *main) {
      // group together by prototype and patch name, so that we can pick one for each unique key
      return [main.libraryInfo.prototype stringByAppendingString:main.libraryInfo.name];
    }];

  // Use the preferred patch info for each prototype
  BOOL useVariant = port != nil;
  DEValueType portType = port.typeInfo.type;
  DEValueSubtype portSubtype = port.typeInfo.subtype;

  NSMutableArray<DEPatchLibraryMain *> *preferredMatches = [NSMutableArray arrayWithCapacity:matchesByUniqueKey.count];
  for (NSString *uniqueKey in matchesByUniqueKey) {
    // Pick out the preferred one from each set of mains with a given key
    DEPatchLibraryMain *preferredMain = [self _preferredMain:matchesByUniqueKey[uniqueKey]
                                                  useVariant:useVariant
                                               mustMatchType:NO
                                                    portType:portType
                                                 portSubtype:portSubtype];
    if (preferredMain) {
      [preferredMatches addObject:preferredMain];
    }
  }
  matches = preferredMatches;

  if (shouldReturnAllInfos) {
    // We will return all infos, so sort by name here, so that they will all be sorted by name when grouped into categories.
    matches =
      [matches sortedArrayUsingComparator:^NSComparisonResult(DEPatchLibraryMain *mainA, DEPatchLibraryMain *mainB) {
        return [mainA.libraryInfo.name localizedCaseInsensitiveCompare:mainB.libraryInfo.name];
      }];
  } else {
    matches =
      [matches sortedArrayUsingComparator:^NSComparisonResult(DEPatchLibraryMain *mainA, DEPatchLibraryMain *mainB) {
        // First sort based on search rank.
        NSNumber *matchA = searchMatches[@(mainA.libraryInfo.identifier)];
        NSNumber *matchB = searchMatches[@(mainB.libraryInfo.identifier)];
        NSComparisonResult result = [matchA compare:matchB];

        // If the same search rank, then sort alphabetically.
        if (result == NSOrderedSame) {
          result = [mainA.libraryInfo.name localizedCaseInsensitiveCompare:mainB.libraryInfo.name];
        }

        return result;
      }];
  }

  // Sorting helpers.

  BOOL (^isLocalLibrary)(NSString *) = ^BOOL(NSString *sourceName) {
    return [sourceName isEqualToString:DEPatchLibraryLocalComponentSourceName];
  };

  BOOL (^isUserLibrary)(NSString *) = ^BOOL(NSString *sourceName) {
    return [sourceName isEqualToString:DEPatchLibraryUserComponentSourceName];
  };

  BOOL (^isOrigamiLibrary)(NSString *) = ^BOOL(NSString *sourceName) {
    return [sourceName isEqualToString:@"Origami"];
  };

  BOOL (^isOther)(NSString *) = ^BOOL(NSString *sourceName) {
    return [sourceName isEqualToString:@"Other"];
  };

  // Group infos first by their sources.
  NSDictionary<NSString *, NSArray<DEPatchLibraryMain *> *> *matchesBySource =
    [matches groupBy:^NSString *(DEPatchLibraryMain *main) {
      return main.libraryInfo.pickerSource;
    }];

  // TODO: This does a few sorts using name, source, and category. This could be in one comparator, instead of a few in-place sorts.

  // Default source sorter behavior has special ordering rules inside.
  NSComparator sourceComparator = ^NSComparisonResult(NSString *sourceA, NSString *sourceB) {
    // Local library should be on top, if present
    if (isLocalLibrary(sourceA)) {
      return NSOrderedAscending;
    } else if (isLocalLibrary(sourceB)) {
      return NSOrderedDescending;
    }

    if (isOrigamiLibrary(sourceA)) {
      return NSOrderedAscending;
    } else if (isOrigamiLibrary(sourceB)) {
      return NSOrderedDescending;
    }

    // User library should be the second highest, if present
    if (isUserLibrary(sourceA)) {
      return NSOrderedAscending;
    } else if (isUserLibrary(sourceB)) {
      return NSOrderedDescending;
    }

    // Other library should be below everything else.
    if (isOther(sourceA)) {
      return NSOrderedDescending;
    } else if (isOther(sourceB)) {
      return NSOrderedAscending;
    }

    // Everything else is sorted alphabetically.
    return [sourceA localizedCaseInsensitiveCompare:sourceB];
  };

  // The final result will be built into this new array of infos by going through in source and then category order.
  NSMutableArray<DEPatchLibraryMain *> *orderedMatches = [NSMutableArray new];

  // Sort the source keys and then enumerate through them in order.
  NSArray<NSString *> *sourceKeys = [matchesBySource.allKeys sortedArrayUsingComparator:sourceComparator];

  [sourceKeys enumerateObjectsUsingBlock:^(NSString *source, NSUInteger sourceIdx, BOOL *sourceStop) {
    NSArray<DEPatchLibraryMain *> *sourceMatches = matchesBySource[source];

    // Group the source infos by category.
    NSDictionary<NSString *, NSArray<DEPatchLibraryMain *> *> *matchesByCategory =
      [sourceMatches groupBy:^NSString *(DEPatchLibraryMain *main) {
        return main.libraryInfo.pickerCategory;
      }];

    NSComparator defaultCategoryComparator = ^NSComparisonResult(NSString *categoryA, NSString *categoryB) {
      // Other category should be below everything else.
      if (isOther(categoryA)) {
        return NSOrderedDescending;
      } else if (isOther(categoryB)) {
        return NSOrderedAscending;
      }

      // Everything else is sorted alphabetically.
      return [categoryA localizedCaseInsensitiveCompare:categoryB];
    };

    NSComparator searchCategoryComparator = ^NSComparisonResult(NSString *categoryA, NSString *categoryB) {
      NSNumber *matchA = searchMatches[@(matchesByCategory[categoryA].firstObject.libraryInfo.identifier)];
      NSNumber *matchB = searchMatches[@(matchesByCategory[categoryB].firstObject.libraryInfo.identifier)];

      // If same rank, then use the default category comparator.
      NSComparisonResult result = [matchA compare:matchB];
      if (result == NSOrderedSame) {
        result = defaultCategoryComparator(categoryA, categoryB);
      }

      return result;
    };

    // Sort categories for this source.
    NSArray<NSString *> *categoryKeys = shouldReturnAllInfos
      ? [matchesByCategory.allKeys sortedArrayUsingComparator:defaultCategoryComparator]
      : [matchesByCategory.allKeys sortedArrayUsingComparator:searchCategoryComparator];

    // Iterate through the categories for this source based on the sorted key order and add infos to result.
    [categoryKeys enumerateObjectsUsingBlock:^(NSString *category, NSUInteger categoryIdx, BOOL *categoryStop) {
      [orderedMatches addObjectsFromArray:matchesByCategory[category]];
    }];
  }];

  return orderedMatches;
}

- (DEPatchLibrarySearchMatch)_matchInfo:(DEPatchLibraryInfo *)info forSearchText:(NSString *)searchText
{
  // NOTE: Assumes searchText is already lowercase!

  // Helpers
  BOOL (^exactly)(NSString *) = ^BOOL(NSString *text) {
    return [text isEqualToString:searchText];
  };

  BOOL (^startsWith)(NSString *) = ^BOOL(NSString *text) {
    return [text hasPrefix:searchText];
  };

  BOOL (^contains)(NSString *) = ^BOOL(NSString *text) {
    return [text containsString:searchText];
  };

  // First we match patch name exactly, then starts with, then contains.
  NSString *name = [info.name localizedLowercaseString];

  if (exactly(name)) {
    return DEPatchLibrarySearchMatchPatchNameExact;
  } else if (startsWith(name)) {
    return DEPatchLibrarySearchMatchPatchNameStartsWith;
  } else if (contains(name)) {
    return DEPatchLibrarySearchMatchPatchNameContains;
  }

  // Next we match any alias exactly, then starts with, then contains. Have to check all for
  // each in priority order so we match the highest rank.
  NSArray<NSString *> *aliases = [info.aliases map:^NSString *(NSString *alias) {
    return [alias localizedLowercaseString];
  }];

  // Any alias exactly.
  if ([aliases de_firstObjectPassingTest:^BOOL(NSString *alias, NSUInteger idx, BOOL *stop) {
        return exactly(alias);
      }] != nil) {
    return DEPatchLibrarySearchMatchAliasExact;
  }

  // Any alias starts with.
  if ([aliases de_firstObjectPassingTest:^BOOL(NSString *alias, NSUInteger idx, BOOL *stop) {
        return startsWith(alias);
      }] != nil) {
    return DEPatchLibrarySearchMatchAliasStartsWith;
  }

  // Any alias contains.
  if ([aliases de_firstObjectPassingTest:^BOOL(NSString *alias, NSUInteger idx, BOOL *stop) {
        return contains(alias);
      }] != nil) {
    return DEPatchLibrarySearchMatchAliasContains;
  }

  // Next we match any category exactly, then starts with, then contains.
  NSString *category = [info.pickerCategory localizedLowercaseString];
  if (exactly(category)) {
    return DEPatchLibrarySearchMatchCategoryExact;
  } else if (startsWith(category)) {
    return DEPatchLibrarySearchMatchCategoryStartsWith;
  } else if (contains(category)) {
    return DEPatchLibrarySearchMatchCategoryContains;
  }

  // Finally we match source exactly, then starts with, then contains, ignoring the builtin source.
  NSString *source = [info.pickerSource localizedLowercaseString];
  if (![source isEqualToString:@"origami"]) { // Ignore matches against our builtin source.
    if (exactly(source)) {
      return DEPatchLibrarySearchMatchSourceExact;
    } else if (startsWith(source)) {
      return DEPatchLibrarySearchMatchSourceStartsWith;
    } else if (contains(source)) {
      return DEPatchLibrarySearchMatchSourceContains;
    }
  }

  return DEPatchLibrarySearchMatchNone;
}

#pragma mark - Prototype

- (DEPatchLibraryInfo *)patchInfoForPrototype:(NSString *)prototype
{
  auto *const libraryMain = [self defaultMainForPrototype:prototype];
  return libraryMain.libraryInfo;
}

- (DEPatchLibraryMain *)defaultMainForPrototype:(NSString *)prototype
{
  auto *const mains = [self mainsWithPrototype:prototype];
  return [self _defaultMain:mains];
}

- (NSArray<DEPatchLibraryMain *> *)mainsWithPrototype:(NSString *)prototype
{
  if (!prototype) {
    return @[];
  }

  NSArray<DEPatchLibraryMain *> *mains = _builtinLibraryMains[prototype];
  if (!mains) {
    DEPatchLibraryMain *m = _externalLibraryMains[prototype];
    if (m) {
      mains = @[ m ];
    }
  }

  return mains;
}

- (DEPatchLibraryMain *)pickerMainForPrototype:(NSString *)prototype
{
  // As patchInfosForSearch:… ranks a prototype's variants when the picker has no port.
  return [self _preferredMain:[self mainsWithPrototype:prototype]
                   useVariant:NO
                mustMatchType:NO
                     portType:DEValueType { }
                  portSubtype:(DEValueSubtype) {}];
}

- (DELibraryInstance)defaultNewInstanceForPrototype:(NSString *)prototype
{
  auto *const defaultMain = [self defaultMainForPrototype:prototype];
  return [defaultMain newUniqueInstance];
}

- (DEPatchLibraryMain *)variantPatchForPrototype:(NSString *)prototype withPortType:(DEValueType)portType
{
  return [self variantPatchForPrototype:prototype
                           withPortType:portType
                      preferPortSubtype:(DEValueSubtype) {}]; // Generic
}

- (DEPatchLibraryMain *)variantPatchForPrototype:(NSString *)prototype
                                    withPortType:(DEValueType)portType
                               preferPortSubtype:(DEValueSubtype)preferPortSubtype
{
  if (!prototype) {
    return nil;
  }

  auto *const mains = [self mainsWithPrototype:prototype];
  return [self _preferredMain:mains useVariant:YES mustMatchType:YES portType:portType portSubtype:preferPortSubtype];
}

#pragma mark - Component Reference

- (DEPatchLibraryInfo *)patchInfoForComponentReference:(DComponentReference *)componentReference
{
  auto *const libraryMain = [self defaultMainForComponentReference:componentReference];
  return libraryMain.libraryInfo;
}

- (DEPatchLibraryMain *)defaultMainForComponentReference:(DComponentReference *)componentReference
{
  auto *const mains = [self mainsWithComponentReference:componentReference];
  return [self _defaultMain:mains];
}

- (NSArray<DEPatchLibraryMain *> *)mainsWithComponentReference:(DComponentReference *)componentReference
{
  if (componentReference.isEmpty) {
    return @[];
  }

  // NOTE: Builtins do not have component references because they are not components, so
  // we only have to look through the external library mains for a match.
  NSMutableArray<DEPatchLibraryMain *> *mains = [NSMutableArray new];
  [_externalLibraryMains enumerateKeysAndObjectsUsingBlock:^(
                           NSString *_Nonnull prototype, DEPatchLibraryMain *_Nonnull main, BOOL *_Nonnull stop) {
    if ([main.externalComponent.component.componentReference isSameExternalComponentMain:componentReference]) {
      [mains addObject:main];
    }
  }];
  return [mains copy];
}

- (DELibraryInstance)defaultNewInstanceForComponentReference:(DComponentReference *)componentReference
{
  auto *const defaultMain = [self defaultMainForComponentReference:componentReference];
  return [defaultMain newUniqueInstance];
}

- (DEPatchLibraryMain *)variantPatchForComponentReference:(DComponentReference *)componentReference
                                             withPortType:(DEValueType)portType
{
  return [self variantPatchForComponentReference:componentReference
                                    withPortType:portType
                               preferPortSubtype:(DEValueSubtype) {}]; // Generic
}

- (DEPatchLibraryMain *)variantPatchForComponentReference:(DComponentReference *)componentReference
                                             withPortType:(DEValueType)portType
                                        preferPortSubtype:(DEValueSubtype)preferPortSubtype
{
  if (componentReference.isEmpty) {
    return nil;
  }

  auto *const mains = [self mainsWithComponentReference:componentReference];
  return [self _preferredMain:mains useVariant:YES mustMatchType:YES portType:portType portSubtype:preferPortSubtype];
}

#pragma mark -

- (DEPatchLibraryMain *)_defaultMain:(NSArray<DEPatchLibraryMain *> *)mains
{
  // Check if one of the mains specifies the default, otherwise just choose the first one.
  for (DEPatchLibraryMain *const main in mains) {
    if (main.libraryInfo.isDefaultVariant) {
      return main;
    }
  }
  return mains.firstObject;
}

- (DEPatchLibraryMain *)_preferredMain:(NSArray<DEPatchLibraryMain *> *)mains
                            useVariant:(BOOL)useVariant
                         mustMatchType:(BOOL)mustMatchType
                              portType:(DEValueType)portType
                           portSubtype:(DEValueSubtype)portSubtype
{
  // Short circuit if only one or fewer possible results.
  if (mains.count <= 1) {
    return mains.firstObject;
  }

  const DEValueSubtype genericSubtype = (DEValueSubtype) {};

  __block DEPatchLibraryMain *typeAndSubtypeMatch = nil;
  __block DEPatchLibraryMain *typeAndGenericMatch = nil;
  __block DEPatchLibraryMain *typeMatchOnly = nil;
  __block DEPatchLibraryMain *floatGenericMatch = nil;
  __block DEPatchLibraryMain *defaultVariantMatch = nil;

  // We don't want to create legacy variants so here we see if there's a preferred variant to create
  DETypeInfo *typeInfo = DETypeInfoForLegacyTypeInfo([DETypeInfo typeInfoWithType:portType subtype:portSubtype]);

  [mains enumerateObjectsUsingBlock:^(DEPatchLibraryMain *main, NSUInteger idx, BOOL *stop) {
    if (useVariant) {
      if (main.libraryInfo.variantType == typeInfo.type) {
        if (DEValueSubtypesAreEqual(main.libraryInfo.variantSubType, typeInfo.subtype)) {
          typeAndSubtypeMatch = main;
          *stop = YES; // We will prefer this over everything else, so we can short circuit here.
        } else if (DEValueSubtypesAreEqual(main.libraryInfo.variantSubType, genericSubtype)) {
          typeAndGenericMatch = main;
        } else if (!typeMatchOnly) {
          typeMatchOnly = main;
        }
      }
    }

    // If we don't have to match the type, then also check for fallbacks.
    if (!mustMatchType) {
      // Float generic
      if (main.libraryInfo.variantType == DEValueType::FLOAT &&
          DEValueSubtypesAreEqual(main.libraryInfo.variantSubType, genericSubtype)) {
        floatGenericMatch = main;
      }
      // Default variant specified
      if (main.libraryInfo.isDefaultVariant) {
        DECReportMustFixIfNotNil(defaultVariantMatch,
                                 @"Multiple variants declare themselves as the default for this prototype!");
        defaultVariantMatch = main;
      }
    }
  }];

  // Grab the first match in order of specificity.
  DEPatchLibraryMain *result = typeAndSubtypeMatch ?: typeAndGenericMatch ?: typeMatchOnly;

  if (result == nil && !mustMatchType) {
    // If we don't have to match the type, then grab the fallback options from specified default,
    // to float generic, or just the first one to have something.
    result = defaultVariantMatch ?: floatGenericMatch ?: mains.firstObject;
  }

  return result;
}

#if DEBUG
- (void)__checkForDuplicateHotkeys
{
  // Check and warn about duplicate hotkeys when in debug to avoid issues.
  NSMutableDictionary *hotkeys = [NSMutableDictionary new];

  void (^checkDuplicateKeys)(DEPatchLibraryInfo *) = ^(DEPatchLibraryInfo *info) {
    for (NSString *hotkey in info.hotkeys) {
      DEPatchLibraryInfo *other = hotkeys[hotkey];
      if (other) {
        DECReportMustFix(
          @"Hotkey \"%@\" defined by \"%@\" was already defined by \"%@\".", hotkey, info.name, other.name);
      } else {
        hotkeys[hotkey] = info;
      }
    }
  };

  for (NSArray<DEPatchLibraryMain *> *mains in _builtinLibraryMains.objectEnumerator) {
    DEPatchLibraryInfo *info = mains.firstObject.libraryInfo;
    checkDuplicateKeys(info);
  }

  for (DEPatchLibraryMain *main in _externalLibraryMains.objectEnumerator) {
    checkDuplicateKeys(main.libraryInfo);
  }
}

#endif

#pragma mark - Editing

- (BOOL)canEditPatch:(DEPatchInstance *)patch
{
  // Only local components can be edited and everything that can be edited is a local component!
  return patch.isLocalComponent || patch.isVirtualLayer;
}

- (BOOL)canEditPatchContainer:(DEPatchContainer *)patch
{
  return patch.isLocalComponent || patch.isVirtualLayer;
}

- (BOOL)isCorePatch:(DEPatchInstance *)patch
{
  return [self isCorePatchPrototype:patch.prototype];
}

- (BOOL)isCorePatchPrototype:(NSString *)prototype
{
  DEPatchLibraryInfo *info = [self patchInfoForPrototype:prototype];
  return (info && info.source.type == DEPatchLibrarySourceTypeCore);
}

- (BOOL)isBuiltin:(DEPatchInstance *)patch
{
  if (patch.builtin == 0) {
    return NO;
  }

  /*
   We need to check that the patch also lives in the core library to ensure it is a builtin patch.
   A builtin patch meaning it is a C++ patch that cannot be editable by a user.

   The builtin property used to indicate this by having a value if it's a builtin patch,
   but overtime this has slightly changed and layer components now have a builtin value,
   but it's not a C++ patch. So we need to do this library check to ensure it's a C++ patch.
  */
  return [self isCorePatch:patch];
}

- (BOOL)canUnlinkPatch:(DEPatchInstance *)patch
{
  // must not be a builtin or must be a component
  return (![self isBuiltin:patch] || patch.isComponent)
    // But cannot unlink if patch is a virtual sublayer
    && ![patch isVirtualLayer];
}

- (BOOL)prototype:(NSString *)prototype existInLibrarySource:(DEPatchLibrarySourceType)source
{
  NSSet<NSNumber *> *librarySources = _prototypeToLibrarySource[prototype];
  return [librarySources containsObject:@(source)];
}

- (BOOL)prototypeIsPartOfUserLibrary:(NSString *)prototype
{
  return [self prototype:prototype existInLibrarySource:DEPatchLibrarySourceTypeUser];
}

#pragma mark - Recent Prototypes

+ (void)recordRecentPrototype:(NSString *)prototype ofType:(DEPatchType)patchType
{
  // Defines how many prototypes can be stored as the 'most recent'.
  static NSUInteger maxPrototypeCount = 10;

  // Read current from preferences.
  NSArray<NSString *> *recentPrototypes = [DEPatchLibrary recentPrototypesOfType:patchType];

  // If prototype already exists in array, remove it, since we will bump to front.
  recentPrototypes = [recentPrototypes filter:^BOOL(NSString *recentPrototype) {
    return ![prototype isEqualToString:recentPrototype];
  }];

  // Add to front of prototypes.
  recentPrototypes = [@[ prototype ] arrayByAddingObjectsFromArray:recentPrototypes];

  // Remove from end if more than the maximum prototypes defined.
  if (recentPrototypes.count > maxPrototypeCount) {
    recentPrototypes = [recentPrototypes subarrayWithRange:NSMakeRange(0, maxPrototypeCount)];
  }

  // Store update version back in preference.
  switch (patchType) {
    case DEPatchTypeNormal:
      DEPreferences.recentGraphPatchPrototypes = recentPrototypes;
      break;

    case DEPatchTypeLayer:
      DEPreferences.recentLayerPatchPrototypes = recentPrototypes;
      break;

    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT(DEPatchType, patchType);
      break;
  }
}

+ (NSArray<NSString *> *)recentPrototypesOfType:(DEPatchType)patchType
{
  switch (patchType) {
    case DEPatchTypeNormal:
      return DEPreferences.recentGraphPatchPrototypes;

    case DEPatchTypeLayer:
      return DEPreferences.recentLayerPatchPrototypes;

    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT(DEPatchType, patchType);
      return @[];
  }
}

#pragma mark - Notifications

- (void)noteUpdated
{
  [[NSNotificationCenter defaultCenter] postNotificationName:DEPatchLibraryUpdatedNotification object:self];
}

- (void)_validateRuntimeTypesOfSubpatch:(DEPatchModel *)subpatch
{
  DEReportMustFixIfNot([subpatch isMemberOfClass:[DEComponentInstance class]] ||
                         [subpatch isMemberOfClass:[DEBuiltinInstance class]],
                       @"instance with prototype %@ is not an instance of DEComponentInstance or DEBuiltinInstance",
                       subpatch.prototype);
}

- (void)validateRuntimeTypesOfPatchLibrary
{
#if DEBUG
  NSMutableArray<DEPatchLibraryMain *> *mains = [NSMutableArray array];
  [self _enumerateAllLibraryMains:^(DEPatchLibraryMain *main, BOOL *stop) {
    [mains addObject:main];
  }];

  for (DEPatchLibraryMain *pvm in mains) {
    NSObject<DEPatchMain> *main = pvm.main;
    DEPatchModel *libraryPatch;
    if ([main isKindOfClass:[DEPatchModel class]]) {
      libraryPatch = static_cast<DEPatchModel *>(main);
    } else {
      libraryPatch = [main valueForKey:@"component"];
    }
    Class expected = libraryPatch.subpatches.count > 0 ? [DEComponent class] : [DEBuiltin class];
    if (![libraryPatch isMemberOfClass:expected] && !DEPatchPrototypeIsVirtualSublayer(libraryPatch.prototype)) {
      DEReportMustFix(@"library patch is not an instance of %@", NSStringFromClass(expected));
    }
    for (DEPatchModel *subpatch in libraryPatch.subpatches) {
      [self _validateRuntimeTypesOfSubpatch:subpatch];
    }
  }
#endif
}

- (BOOL)canChangeTypeOfPatch:(DEPatchInstance *)patchInstance
{
  if ([patchInstance.prototype isEqualToString:DEPatchPrototypeWirelessReceiver]) {
    return NO;
  }

  return [self supportedTypesForPatch:patchInstance].count > 1;
}

- (NSArray<DETypeInfo *> *)supportedTypesForPatch:(DEPatchInstance *)patchInstance
{
  NSArray<DEPatchLibraryMain *> *prototypes = [self mainsWithPrototype:patchInstance.prototype];
  // Turn these into supported types
  NSMutableSet<DETypeInfo *> *supportedTypesSet = [NSMutableSet set];
  for (DEPatchLibraryMain *obj in prototypes) {
    const auto type = obj.libraryInfo.variantType;
    const auto subtype = obj.libraryInfo.variantSubType;

    // Check if this variant should show up in the editor. We do this in the editor to allow comps to work correctly
    // in the engine/viewer but certain builds of Origami may not be able to use all the types in the editor
    if (DEVariantSupported(type, subtype)) {
      [supportedTypesSet addObject:[DETypeInfo typeInfoWithType:type subtype:subtype]];
    }
  }
  return [supportedTypesSet allObjects];
}

#pragma mark DEExternalComponentClassificator

static BOOL isThirdPartySystemComponent(NSString *prototype, DEPatchLibrary *patchLibrary, DESystemLookup *systemLookup)
{
  if (![systemLookup systemInfoForComponentPrototype:prototype]) {
    return NO;
  }
  if ([patchLibrary isCorePatchPrototype:prototype]) {
    return NO;
  }

  return YES;
}

- (BOOL)externalComponentIsFromCoreLibrary:(nonnull DEExternalComponent *)component
{
  return !isThirdPartySystemComponent(component.prototype, self, _systemLookup);
}

- (BOOL)instanceIsFromCoreLibrary:(nonnull DEComponentInstance *)instance
{
  return !isThirdPartySystemComponent(instance.prototype, self, _systemLookup);
}


@end
