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

#import "DEStyleLibrary.h"

#import <DEReportObjC/DEReportObjC.h>
#import <EditorUtils/DEUndoManager.h>
#import <EngineBridge/DEEngineBridge.h>
#import <Log/DLog.h>
#import <Model/DEColorStyleModel.h>
#import <Model/DECommonPorts.h>
#import <Model/DEComposition.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortModel.h>
#import <Model/DETextStyleCategory.h>
#import <Model/DETextStyleConfigModel.h>
#import <Model/DETextStyleModel.h>
#import <Model/DETypeKitModel+JSON.h>
#import <Model/DEValue.h>
#import <Utils/NSArray+DAdditions.h>
#import <Utils/NSDictionary+DAdditions.h>

#import "DEPortValuesManager.h"
#import "DESharedStyledSystems.h"
#import "DEStyledSystemInfo+Search.h"
#import "DETypeKitModel+Search.h"

NS_ASSUME_NONNULL_BEGIN

@interface DEStyleLibrary ()
@property (nonatomic, copy) DESharedStyledSystems *systemsInLibrary;
@property (nonatomic, readonly, copy) NSDictionary<NSString *, DEStyledSystemInfo *> *systemsCachedInDocument;
@property (nonatomic, weak) DEEngineBridge *engineBridge;
@property (nonatomic, weak) DEUndoManager *undoManager;
@end

@implementation DEStyleLibrary
- (instancetype)initWithEngineBridge:(DEEngineBridge *)engineBridge undoManager:(DEUndoManager *)undoManager
{
  self = [super init];
  if (!self) {
    return nil;
  }
  _engineBridge = engineBridge;
  _systemsCachedInDocument = @{};
  _undoManager = undoManager;
  return self;
}

- (NSDictionary<NSString *, DEStyledSystemInfo *> *)stylesToUpgrade
{
  NSMutableDictionary<NSString *, DEStyledSystemInfo *> *stylesToUpgrade = [@{} mutableCopy];
  for (NSString *systemIdentifier in _systemsCachedInDocument) {
    DEStyledSystemInfo *currentStyle = _systemsCachedInDocument[systemIdentifier];
    DEStyledSystemInfo *sharedStyle = [_systemsInLibrary styledSystemWithIdentifier:systemIdentifier];
    if (sharedStyle && ![sharedStyle isEqual:currentStyle]) {
      stylesToUpgrade[systemIdentifier] = sharedStyle;
    }
  }

  return [stylesToUpgrade copy];
}

- (void)upgradeStyles:(NSDictionary<NSString *, DEStyledSystemInfo *> *)styles
{
  DEReportMustFixIfNotMainThread();
  NSDictionary<NSString *, DEStyledSystemInfo *> *newCachedStyles =
    [(self.systemsCachedInDocument ?: @{}) dictionaryByAddingDictionary:styles];
  [self setNewCachedStylesAndReconcileWithEngine:newCachedStyles registerUndo:YES];
}

- (void)setNewCachedStylesAndReconcileWithEngine:(NSDictionary<NSString *, DEStyledSystemInfo *> *)newCachedStylesMap
                                    registerUndo:(BOOL)registerUndo
{
  if (registerUndo) {
    NSDictionary<NSString *, DEStyledSystemInfo *> *oldCachedStyles = [self.systemsCachedInDocument copy];
    [_undoManager registerUndoWithTarget:self
                                 handler:^(DEStyleLibrary *target) {
                                   [target setNewCachedStylesAndReconcileWithEngine:oldCachedStyles registerUndo:YES];
                                 }];
  }

  NSMutableArray<DEStyledSystemInfo *> *addedToCache = [NSMutableArray array];
  NSMutableArray<DEStyledSystemInfo *> *removedFromCache = [NSMutableArray array];

  for (NSString *designSystemIdentifier in newCachedStylesMap) {
    DEStyledSystemInfo *newCachedStyle = newCachedStylesMap[designSystemIdentifier];
    if (![newCachedStyle isEqual:self.systemsCachedInDocument[designSystemIdentifier]]) {
      [addedToCache addObject:newCachedStyle];
    }
  }
  for (NSString *designSystemIdentifier in self.systemsCachedInDocument) {
    if (newCachedStylesMap[designSystemIdentifier] == nil) {
      DEStyledSystemInfo *oldSystem = self.systemsCachedInDocument[designSystemIdentifier];
      [removedFromCache addObject:oldSystem];
    }
  }

  if (addedToCache.count > 0 || removedFromCache.count > 0) {
    [self.engineBridge updateDesignSystemWithAddedSystems:addedToCache removedSystems:removedFromCache completion:NULL];
  }
  _systemsCachedInDocument = [newCachedStylesMap copy];
}

- (void)setStylesCachedInDocumentAlreadyInEngine:(nullable NSDictionary<NSString *, DEStyledSystemInfo *> *)styles
{
  DEReportMustFixIfNotMainThread();
  _systemsCachedInDocument = [styles ?: @{} copy];
}

- (void)setSharedStyleSystems:(DESharedStyledSystems *)systems
{
  DEReportMustFixIfNotMainThread();
  _systemsInLibrary = systems;
}

- (nullable DEStyledSystemInfo *)systemWithIdentifier:(NSString *)identifier
{
  if (identifier.length == 0) {
    return nil;
  }
  DEStyledSystemInfo *system = _systemsCachedInDocument[identifier];
  if (system) {
    return system;
  }
  return [_systemsInLibrary styledSystemWithIdentifier:identifier];
}

- (NSArray<DETextStyleModel *> *)textStylesForDesignSystem:(nonnull NSString *)designSystemIdentifier
                                               forPlatform:(NSString *)platform
{
  DETypeKitModel *typeKitModel = [self systemWithIdentifier:designSystemIdentifier].typeKitModel;
  NSMutableArray<DETextStyleModel *> *filteredTextStyles = [NSMutableArray new];
  for (DETextStyleCategory *category in typeKitModel.textStyleCategories) {
    for (DETextStyleModel *textStyleModel in category.textStyles) {
      if (textStyleModel.platformStyles[platform]) {
        [filteredTextStyles addObject:textStyleModel];
      }
    }
  }

  return [filteredTextStyles copy];
}

- (NSArray<DETextStyleCategory *> *)textStyleCategoriesForDesignSystem:(nonnull NSString *)designSystemIdentifier
                                                           forPlatform:(NSString *)platform
{
  DETypeKitModel *typeKitModel = [self systemWithIdentifier:designSystemIdentifier].typeKitModel;
  NSMutableArray<DETextStyleCategory *> *filteredCategories = [NSMutableArray new];
  // Make a copy of the categories containing only textStyles which are relevant on this platform
  for (DETextStyleCategory *category in typeKitModel.textStyleCategories) {
    NSMutableArray<DETextStyleModel *> *styles = [NSMutableArray array];

    for (DETextStyleModel *textStyleModel in category.textStyles) {
      if (textStyleModel.platformStyles[platform]) {
        [styles addObject:textStyleModel];
      }
    }

    if (styles.count > 0) {
      [filteredCategories addObject:[[DETextStyleCategory alloc] initWithName:category.name textStyles:styles]];
    }
  }

  return filteredCategories;
}

- (nullable NSArray<DEColorUsageStyleAndModel *> *)colorsForTextStyle:(NSString *)textStylesIdentifier
                                                      forDesignSystem:(NSString *)designSystemIdentifier
                                                          forPlatform:(NSString *)platform
{
  return [[self systemWithIdentifier:designSystemIdentifier] colorsForTextStyle:textStylesIdentifier
                                                                    forPlatform:platform];
}

- (nullable NSArray<DEColorUsageStyleAndModel *> *)commonColorsForTextStyles:(NSArray<NSString *> *)textStyles
                                                              inDesignSystem:(NSString *)designSystem
                                                                 forPlatform:(NSString *)platform
{
  if (textStyles.count == 0) {
    return nil;
  }

  DETypeKitModel *typeKitModel = [self systemWithIdentifier:designSystem].typeKitModel;

  NSMutableArray<NSString *> *filteredTextStyle = [[textStyles filter:^(NSString *identifier) {
    return (BOOL)(typeKitModel.textStyles[identifier] != nil);
  }] mutableCopy];

  if (filteredTextStyle.count == 0 || filteredTextStyle.count != textStyles.count) {
    return nil;
  }

  NSMutableOrderedSet<NSString *> *colorStyles = [NSMutableOrderedSet orderedSet];

  // Add the color styles of the first text style and remove from inspection
  NSString *firstTextStyleId = [filteredTextStyle firstObject];
  [colorStyles addObjectsFromArray:[typeKitModel supportedColorStylesForTextStyle:firstTextStyleId
                                                                      forPlatform:platform]];
  [filteredTextStyle removeObjectAtIndex:0];

  // Do a union check for the remaining text styles
  for (NSString *styleId in filteredTextStyle) {
    // If there is no styles, then there won't be any common styles so return no color styles
    NSArray<NSString *> *supportedColors = [typeKitModel supportedColorStylesForTextStyle:styleId forPlatform:platform];
    if (supportedColors == 0) {
      return nil;
    }

    // Get the intersected color styles
    [colorStyles intersectOrderedSet:[NSOrderedSet orderedSetWithArray:supportedColors]];

    // If after intersection and there is no more colors, mean no common colors
    if (colorStyles.count == 0) {
      return nil;
    }
  }

  return [[colorStyles array] map:^(NSString *colorUsageIdentifier) {
    return [self colorForColorUsageIdentifier:colorUsageIdentifier forDesignSystem:designSystem];
  }];
}

- (DEColorUsageStyleAndModel *)colorForColorUsageIdentifier:(NSString *)identifier
                                            forDesignSystem:(NSString *)designSystemId
{
  DEStyledSystemInfo *system = [self systemWithIdentifier:designSystemId];
  return [system colorFromColorUsageIdentifier:identifier];
}

- (nullable DEColorUsageStyleAndModel *)defaultColorForTextStyle:(NSString *)textStyleIdentifier
                                                 forDesignSystem:(NSString *)designSystemIdentifier
                                                     forPlatform:(NSString *)platform
{
  DETypeKitModel *typeKitModel = [self systemWithIdentifier:designSystemIdentifier].typeKitModel;
  NSArray<NSString *> *supportedColors = [typeKitModel supportedColorStylesForTextStyle:textStyleIdentifier
                                                                            forPlatform:platform];
  return [self colorForColorUsageIdentifier:supportedColors.firstObject forDesignSystem:designSystemIdentifier];
}

- (nullable DETextStyleConfigModel *)defaultTextStyleForDesignSystem:(NSString *)designSystemIdentifier
                                                         forPlatform:(NSString *)platform
{
  DETextStyleModel *textModel =
    [self textStylesForDesignSystem:designSystemIdentifier forPlatform:platform].firstObject;
  return textModel.platformStyles[platform];
}

- (NSArray<DEStyledSystemInfo *> *)textStyledSystemsforPlatform:(NSString *)platform
{
  NSMutableDictionary<NSString *, DEStyledSystemInfo *> *systems =
    [([_systemsInLibrary textStyledSystemsForPlatform:platform] ?: @{}) mutableCopy];
  for (NSString *identifier in _systemsCachedInDocument) {
    DEStyledSystemInfo *system = _systemsCachedInDocument[identifier];
    if ([system.typeKitModel.supportedPlatforms containsObject:platform]) {
      // Replaces any new style with old cached version
      systems[identifier] = system;
    } else {
      // Delete the system since the old cached version doesn't support the platform
      [systems removeObjectForKey:identifier];
    }
  }

  NSArray<DEStyledSystemInfo *> *styledSystems = [systems allValues];
  NSSortDescriptor *nameSortDescriptor =
    [[NSSortDescriptor alloc] initWithKey:@"name" ascending:YES selector:@selector(localizedCaseInsensitiveCompare:)];
  NSSortDescriptor *identifierSortDescriptor =
    [[NSSortDescriptor alloc] initWithKey:@"identifier"
                                ascending:YES
                                 selector:@selector(localizedCaseInsensitiveCompare:)];
  return [styledSystems sortedArrayUsingDescriptors:@[ nameSortDescriptor, identifierSortDescriptor ]];
}

#pragma mark - Design System Register/Add/Remove

- (void)updateListOfUsedDesignSystemsWithComposition:(DEComposition *)composition
                                    staticPortValues:(DIdentifierDictionary<DEValue *> *)staticPortValues
{
  DEReportMustFixIfNotMainThread();

  NSMutableSet<NSString *> *referencedDesignSystems = [NSMutableSet set];

  /*
   If normalization is not on then we recurse through the denormalized patches in the root to find all components.
   */
  [self _checkForUsedDesignSystemsInPatches:composition.root.patchGraph.patches
                           staticPortValues:staticPortValues
                               addResultsTo:referencedDesignSystems];
  for (DEComponent *component in composition.documentComponents) {
    [self _checkForUsedDesignSystemsInPatches:component.patchGraph.patches
                             staticPortValues:staticPortValues
                                 addResultsTo:referencedDesignSystems];
  }

  for (DEExternalComponent *const component in composition.externalComponents) {
    [self _checkForUsedDesignSystemsInPatches:component.component.patchGraph.patches
                             staticPortValues:component.staticValues
                                 addResultsTo:referencedDesignSystems];

    [component enumerateAllDirectAndTransitiveDependencies:^DEExternalComponentDependencyTraversalNext(
                 DEExternalComponent *dependency) {
      [self _checkForUsedDesignSystemsInPatches:dependency.component.patchGraph.patches
                               staticPortValues:component.staticValues
                                   addResultsTo:referencedDesignSystems];
      return DEExternalComponentDependencyTraversalKeepTraversing;
    }];
  }

  /*
   Now that we know which ones are referenced we need to make sure the correct ones are in the document cache.
   */
  NSMutableDictionary<NSString *, DEStyledSystemInfo *> *newCachedStyles = [NSMutableDictionary new];

  for (NSString *designSystemIdentifier in referencedDesignSystems) {
    DEStyledSystemInfo *style = self.systemsCachedInDocument[designSystemIdentifier]
      ?: [_systemsInLibrary styledSystemWithIdentifier:designSystemIdentifier];
    if (style) {
      newCachedStyles[designSystemIdentifier] = style;
    }
  }
  [self setNewCachedStylesAndReconcileWithEngine:newCachedStyles registerUndo:NO];
}

- (void)_checkForUsedDesignSystemsInPatches:(NSArray<DEPatchInstance *> *)patches
                           staticPortValues:(DIdentifierDictionary<DEValue *> *)staticPortValues
                               addResultsTo:(NSMutableSet<NSString *> *)results
{
  for (DEPatchInstance *patch in patches) {
    // Update this patch if needed
    if (patch.isStylableWithDesignSystem) {
      DEPortModel *portModel = [patch findInputPortWithTag:DELayerPortTag::DesignSystem];
      DEValue *value = staticPortValues[portModel.identifier];
      if (value) {
        NSString *designSystem = [value stringValue];
        if (designSystem.length > 0) {
          [results addObject:designSystem];
        }
      }
    }
  }
}

- (void)ensureDesignSystemIsCached:(NSString *)designSystemIdentifier
{
  DEReportMustFixIfNotMainThread();

  if (self.systemsCachedInDocument[designSystemIdentifier] == nil) {
    if (DEStyledSystemInfo *sharedStyle = [_systemsInLibrary styledSystemWithIdentifier:designSystemIdentifier]) {
      auto newCachedStyles = [(self.systemsCachedInDocument ?: @{}) dictionaryBySettingObject:sharedStyle
                                                                                       forKey:designSystemIdentifier];
      [self setNewCachedStylesAndReconcileWithEngine:newCachedStyles registerUndo:NO];
    }
  }
}

@end

NS_ASSUME_NONNULL_END
