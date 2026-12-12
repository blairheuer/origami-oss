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

#import "DEBuiltinLibrary.h"

#import <Common/DPlatforms.h>
#import <Engine/core/builtins.h>
#import <Engine/util/shortcutkey_utils.h>
#import <EngineTypeAdapter/objc_interop.h>
#import <Model/DComponentReference+Utils.h>
#import <Model/DEBuiltin+TypeVariance.h>
#import <Model/DECommonPatches.h>
#import <Model/DECommonPorts.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DEModelWireModel.h>
#import <Model/DEPatchEditorData+Mutations.h>
#import <Model/DEPatchEditorData+Utils.h>
#import <Model/DEPatchEditorDataLibraryInfo.h>
#import <Model/DEPatchEditorDataLibraryInfoBuilder.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Utils.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel.h>
#import <Model/DETypeInfo.h>
#import <Model/DETypeInfo+Factories.h>
#import <Model/DEValue.h>
#import <DiamondPreferences/DEPreferences.h>
#import <Utils/NSArray+DAdditions.h>
#import <diamond/foundation/builtin_to_prototype.h>

using namespace diamond;
using namespace diamond::engine;

@implementation DEBuiltinLibrary

+ (instancetype)sharedLibrary
{
  static DEBuiltinLibrary *sLibrary = [[self alloc] init];
  return sLibrary;
}

- (instancetype)init
{
  self = [super init];
  if (!self) {
    return nil;
  }

  // Load the builtins
  auto builtinRegistry = getSharedBuiltinRegistry();

  NSMutableArray<DEBuiltin *> *mains = [NSMutableArray array];
  for (const auto &patch : builtinRegistry->prototypePatches()) {
    DEBuiltin *builtinMain = patchModelFromWirePatch(patch);
    // All identifiers are 0 (including the port IDs) until this is called
    builtinMain = [builtinMain copyByChangingAllIdentifiersRecursively];
    [mains addObject:builtinMain];
  }

  /**
   The reason we have these here is that these mains are builtins (executed in the engine as code)
   but we want a different prototype and/or editor data so that we can customize the appearence of this
   patches.
   */
  [mains addObject:[self _variableFontSelectorMain]];
  [mains addObject:[self _builtinImageMain]];
  [mains addObject:[self _builtinVideoMain]];
  [mains addObject:[self _builtinSoundMain]];
  [mains addObject:[self _builtinKeyframesMain]];
  [mains addObject:[self _builtinLottieAnimation]];
  [mains addObject:[self _builtinModel3DMain]];

  _builtinMains = [mains copy];

  return self;
}

NS_ASSUME_NONNULL_BEGIN

- (nullable DEBuiltin *)builtinForPrototype:(NSString *)prototype
                                   withType:(DEValueType)type
                                    subtype:(DEValueSubtype)subtype
{
  if (!prototype || [@"" isEqualToString:prototype]) {
    return nil;
  }

  DEBuiltin *main = [_builtinMains de_firstObjectPassingTest:^BOOL(DEBuiltin *m, NSUInteger idx, BOOL *stop) {
    return [prototype isEqualToString:m.prototype] && m.typeVariant == type &&
      DEValueSubtypesAreEqual(m.subtypeVariant, subtype);
  }];
  return main;
}

- (nullable DEBuiltin *)builtinForPrototype:(NSString *)prototype withType:(DEValueType)type
{
  if (!prototype || [@"" isEqualToString:prototype]) {
    return nil;
  }

  DEBuiltin *main = [_builtinMains de_firstObjectPassingTest:^BOOL(DEBuiltin *m, NSUInteger idx, BOOL *stop) {
    return
      [prototype isEqualToString:m.prototype] && m.typeVariant == type && DEValueSubtypeIsGeneric(m.subtypeVariant);
  }];
  return main;
}

NS_ASSUME_NONNULL_END

- (DEBuiltin *)_variableFontSelectorMain
{
  // A fake builtin: picking it in the Patch Picker runs the Variable Font
  // Selector UI, which generates and inserts a JavaScript patch (it is not itself
  // executed in the engine).
  DEPatchEditorDataLibraryInfo *info =
    [[[[[DEPatchEditorDataLibraryInfoBuilder patchEditorDataLibraryInfo] withSystem:DRSystemFDS] withCategory:@"Text"]
      withUseNewDocumentation:YES] build];

  return [DEBuiltin modelWithIdentifier:DEIdentifierCreate()
                                builtin:0
                              prototype:DEPatchPrototypeLayerPluginVariableFont
                     componentReference:[DComponentReference emptyBecauseNotAComponent]
                                   type:DEPatchTypeNormal
                                   name:@"Variable Font"
                                 inputs:@[]
                                outputs:@[]
                             patchGraph:[DEPatchGraph empty]
                         layerHierarchy:nil
                             editorData:[[DEPatchEditorData emptyRootEditorData] modelWithLibraryInfo:info]
                    replaceableBuiltins:nil
                       isPatchEphemeral:NO];
}

- (DEBuiltin *)_builtinImageMain
{
  DEPatchEditorDataLibraryInfo *info =
    [[[[[DEPatchEditorDataLibraryInfoBuilder patchEditorDataLibraryInfo] withCategory:@"Media"] withTags:@[ @"hidden" ]]
      withUseNewDocumentation:YES] build];

  return [DEBuiltin
    modelWithIdentifier:4481858776757901529U
                builtin:(DEIdentifier)diamond::engine::Builtin::SPLITTER
              prototype:DEPatchPrototypeImage
     componentReference:[DComponentReference emptyBecauseNotAComponent]
                   type:DEPatchTypeNormal
                   name:@"Image"
                 inputs:@[ [[DEPortModel alloc] initWithName:nil
                                                  identifier:17793005385427266717U
                                                         tag:DESplitterPortTagInput
                                                    typeInfo:[DETypeInfo typeInfoWithType:DEValueType::IMAGE]
                                                defaultValue:[DEValue valueWithImage:DEIdentifierInvalid]
                                                  editorData:[DEPortEditorData hidePort]
                                                loopBehavior:DEPortLoopBehavior::Default
                                               virtualPortID:DEIdentifierInvalid] ]
                outputs:@[ [[DEPortModel alloc] initWithName:nil
                                                  identifier:611687111408604088U
                                                         tag:DESplitterPortTagResult
                                                    typeInfo:[DETypeInfo typeInfoWithType:DEValueType::IMAGE]
                                                defaultValue:[DEValue valueWithImage:DEIdentifierInvalid]
                                                  editorData:[DEPortEditorData hideValue]
                                                loopBehavior:DEPortLoopBehavior::Default
                                               virtualPortID:DEIdentifierInvalid] ]
             patchGraph:[DEPatchGraph empty]
         layerHierarchy:[DELayerHierarchy empty]
             editorData:[[DEPatchEditorData editorDataWithPosition:CGPointMake(66, 25)] modelWithLibraryInfo:info]
    replaceableBuiltins:@[]
       isPatchEphemeral:NO];
}

- (DEBuiltin *)_builtinVideoMain
{
  DEPatchEditorDataLibraryInfo *info =
    [[[[[DEPatchEditorDataLibraryInfoBuilder patchEditorDataLibraryInfo] withCategory:@"Media"] withTags:@[ @"hidden" ]]
      withUseNewDocumentation:YES] build];

  return [DEBuiltin
    modelWithIdentifier:5294481858776757901U
                builtin:(DEIdentifier)diamond::engine::Builtin::SPLITTER
              prototype:DEPatchPrototypeVideo
     componentReference:[DComponentReference emptyBecauseNotAComponent]
                   type:DEPatchTypeNormal
                   name:@"Video"
                 inputs:@[ [[DEPortModel alloc] initWithName:nil
                                                  identifier:17793005385427266717U
                                                         tag:DESplitterPortTagInput
                                                    typeInfo:[DETypeInfo typeInfoWithType:DEValueType::VIDEO]
                                                defaultValue:[DEValue valueWithVideo:DEIdentifierInvalid]
                                                  editorData:[DEPortEditorData hidePort]
                                                loopBehavior:DEPortLoopBehavior::Default
                                               virtualPortID:DEIdentifierInvalid] ]
                outputs:@[ [[DEPortModel alloc] initWithName:nil
                                                  identifier:611687111408604088
                                                         tag:DESplitterPortTagResult
                                                    typeInfo:[DETypeInfo typeInfoWithType:DEValueType::VIDEO]
                                                defaultValue:[DEValue valueWithVideo:DEIdentifierInvalid]
                                                  editorData:[DEPortEditorData hideValue]
                                                loopBehavior:DEPortLoopBehavior::Default
                                               virtualPortID:DEIdentifierInvalid] ]
             patchGraph:[DEPatchGraph empty]
         layerHierarchy:[DELayerHierarchy empty]
             editorData:[[DEPatchEditorData editorDataWithPosition:CGPointMake(66, 25)] modelWithLibraryInfo:info]
    replaceableBuiltins:@[]
       isPatchEphemeral:NO];
}

- (DEBuiltin *)_builtinSoundMain
{
  DEPatchEditorDataLibraryInfo *info =
    [[[[[DEPatchEditorDataLibraryInfoBuilder patchEditorDataLibraryInfo] withCategory:@"Media"] withTags:@[ @"hidden" ]]
      withUseNewDocumentation:YES] build];

  return [DEBuiltin
    modelWithIdentifier:9015294481858776757U
                builtin:(DEIdentifier)diamond::engine::Builtin::SPLITTER
              prototype:DEPatchPrototypeSound
     componentReference:[DComponentReference emptyBecauseNotAComponent]
                   type:DEPatchTypeNormal
                   name:@"Sound"
                 inputs:@[ [[DEPortModel alloc] initWithName:nil
                                                  identifier:17793005385427266717U
                                                         tag:DESplitterPortTagInput
                                                    typeInfo:[DETypeInfo typeInfoWithType:DEValueType::SOUND]
                                                defaultValue:[DEValue valueWithSound:DEIdentifierInvalid]
                                                  editorData:[DEPortEditorData defaultEditorData]
                                                loopBehavior:DEPortLoopBehavior::Default
                                               virtualPortID:DEIdentifierInvalid] ]
                outputs:@[ [[DEPortModel alloc] initWithName:nil
                                                  identifier:611687111408604088U
                                                         tag:DESplitterPortTagResult
                                                    typeInfo:[DETypeInfo typeInfoWithType:DEValueType::SOUND]
                                                defaultValue:[DEValue valueWithSound:DEIdentifierInvalid]
                                                  editorData:[DEPortEditorData hideValue]
                                                loopBehavior:DEPortLoopBehavior::Default
                                               virtualPortID:DEIdentifierInvalid] ]
             patchGraph:[DEPatchGraph empty]
         layerHierarchy:[DELayerHierarchy empty]
             editorData:[[DEPatchEditorData editorDataWithPosition:CGPointMake(66, 25)] modelWithLibraryInfo:info]
    replaceableBuiltins:@[]
       isPatchEphemeral:NO];
}

- (DEBuiltin *)_builtinKeyframesMain
{
  DEPatchEditorDataLibraryInfo *info =
    [[[[[DEPatchEditorDataLibraryInfoBuilder patchEditorDataLibraryInfo] withCategory:@"Media"] withTags:@[ @"hidden" ]]
      withUseNewDocumentation:YES] build];

  return [DEBuiltin
    modelWithIdentifier:241816456369832011
                builtin:(DEIdentifier)diamond::engine::Builtin::SPLITTER
              prototype:DEPatchPrototypeKeyframes
     componentReference:[DComponentReference emptyBecauseNotAComponent]
                   type:DEPatchTypeNormal
                   name:@"Keyframes File"
                 inputs:@[ [[DEPortModel alloc] initWithName:nil
                                                  identifier:7367716672839839713U
                                                         tag:DESplitterPortTagInput
                                                    typeInfo:[DETypeInfo typeInfoWithType:DEValueType::KEYFRAMES]
                                                defaultValue:[DEValue valueWithKeyframes:DEIdentifierInvalid]
                                                  editorData:[DEPortEditorData hidePort]
                                                loopBehavior:DEPortLoopBehavior::Default
                                               virtualPortID:DEIdentifierInvalid] ]
                outputs:@[ [[DEPortModel alloc] initWithName:nil
                                                  identifier:4067600741865672904U
                                                         tag:DESplitterPortTagResult
                                                    typeInfo:[DETypeInfo typeInfoWithType:DEValueType::KEYFRAMES]
                                                defaultValue:[DEValue valueWithKeyframes:DEIdentifierInvalid]
                                                  editorData:[DEPortEditorData hideValue]
                                                loopBehavior:DEPortLoopBehavior::Default
                                               virtualPortID:DEIdentifierInvalid] ]
             patchGraph:[DEPatchGraph empty]
         layerHierarchy:[DELayerHierarchy empty]
             editorData:[[DEPatchEditorData editorDataWithPosition:CGPointMake(66, 25)] modelWithLibraryInfo:info]
    replaceableBuiltins:@[]
       isPatchEphemeral:NO];
}

- (DEBuiltin *)_builtinLottieAnimation
{
  DEPatchEditorDataLibraryInfo *info =
    [[[[[DEPatchEditorDataLibraryInfoBuilder patchEditorDataLibraryInfo] withCategory:@"Media"] withTags:@[ @"hidden" ]]
      withUseNewDocumentation:YES] build];

  return [DEBuiltin
    modelWithIdentifier:2394476758746557901U
                builtin:(DEIdentifier)diamond::engine::Builtin::SPLITTER
              prototype:DEPatchPrototypeLottieAnimation
     componentReference:[DComponentReference emptyBecauseNotAComponent]
                   type:DEPatchTypeNormal
                   name:@"Lottie Animation"
                 inputs:@[ [[DEPortModel alloc] initWithName:nil
                                                  identifier:13793995399420066717U
                                                         tag:DESplitterPortTagInput
                                                    typeInfo:[DETypeInfo typeInfoWithType:DEValueType::LOTTIE_ANIMATION]
                                                defaultValue:[DEValue valueWithVideo:DEIdentifierInvalid]
                                                  editorData:[DEPortEditorData hidePort]
                                                loopBehavior:DEPortLoopBehavior::Default
                                               virtualPortID:DEIdentifierInvalid] ]
                outputs:@[ [[DEPortModel alloc] initWithName:nil
                                                  identifier:361687221400604068
                                                         tag:DESplitterPortTagResult
                                                    typeInfo:[DETypeInfo typeInfoWithType:DEValueType::LOTTIE_ANIMATION]
                                                defaultValue:[DEValue valueWithVideo:DEIdentifierInvalid]
                                                  editorData:[DEPortEditorData hideValue]
                                                loopBehavior:DEPortLoopBehavior::Default
                                               virtualPortID:DEIdentifierInvalid] ]
             patchGraph:[DEPatchGraph empty]
         layerHierarchy:[DELayerHierarchy empty]
             editorData:[[DEPatchEditorData editorDataWithPosition:CGPointMake(66, 25)] modelWithLibraryInfo:info]
    replaceableBuiltins:@[]
       isPatchEphemeral:NO];
}

- (DEBuiltin *)_builtinModel3DMain
{
  DEPatchEditorDataLibraryInfo *info =
    [[[[[DEPatchEditorDataLibraryInfoBuilder patchEditorDataLibraryInfo] withCategory:@"Media"] withTags:@[ @"hidden" ]]
      withUseNewDocumentation:YES] build];

  return [DEBuiltin
    modelWithIdentifier:7394476758746557903U
                builtin:(DEIdentifier)diamond::engine::Builtin::SPLITTER
              prototype:DEPatchPrototypeModel3D
     componentReference:[DComponentReference emptyBecauseNotAComponent]
                   type:DEPatchTypeNormal
                   name:@"3D Model"
                 inputs:@[ [[DEPortModel alloc] initWithName:nil
                                                  identifier:1879300538542266718U
                                                         tag:DESplitterPortTagInput
                                                    typeInfo:[DETypeInfo typeInfoWithType:DEValueType::MODEL_3D]
                                                defaultValue:[DEValue valueWith3DModel:DEIdentifierInvalid]
                                                  editorData:[DEPortEditorData hidePort]
                                                loopBehavior:DEPortLoopBehavior::Default
                                               virtualPortID:DEIdentifierInvalid] ]
                outputs:@[ [[DEPortModel alloc] initWithName:nil
                                                  identifier:711687111408604089U
                                                         tag:DESplitterPortTagResult
                                                    typeInfo:[DETypeInfo typeInfoWithType:DEValueType::MODEL_3D]
                                                defaultValue:[DEValue valueWith3DModel:DEIdentifierInvalid]
                                                  editorData:[DEPortEditorData hideValue]
                                                loopBehavior:DEPortLoopBehavior::Default
                                               virtualPortID:DEIdentifierInvalid] ]
             patchGraph:[DEPatchGraph empty]
         layerHierarchy:[DELayerHierarchy empty]
             editorData:[[DEPatchEditorData editorDataWithPosition:CGPointMake(66, 25)] modelWithLibraryInfo:info]
    replaceableBuiltins:@[]
       isPatchEphemeral:NO];
}

@end
