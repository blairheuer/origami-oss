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

#import "DEPatchUpgradeUtils.h"

#import <Model/DECommonPatches.h>
#import <Model/DECommonPorts.h>
#import <Model/DEConnectionModel.h>
#import <Model/DELayer.h>
#import <Model/DELayer+Mutations.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DEPatchEditorData+Mutations.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchInstance+TypeVariance.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPatchModel+Utils.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel+Mutations.h>
#import <Model/DETypeInfo.h>
#import <Model/DETypeInfo+Factories.h>
#import <Model/DEValue.h>
#import <Model/NSNumber+DEIdentifier.h>
#import <Utils/NSArray+DAdditions.h>

NSDictionary<NSNumber *, NSNumber *> *
findChangedPortIdentifiersAfterUpgradeUsingTagAndName(NSArray<DEPortModel *> *oldPorts,
                                                      NSArray<DEPortModel *> *newPorts);

NSString *prototypeForPatchUpgrade(NSString *prototype, const DEIdentifier builtin, const BOOL isLayer)
{
  static NSDictionary<NSString *, NSString *> *layerPrototypeReplacements;
  static NSDictionary<NSString *, NSString *> *graphPrototypeReplacements;

  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    layerPrototypeReplacements = @ {
      DEPatchPrototypeImage : DEPatchPrototypeImageLayer,
      DEPatchPrototypeYogaGroup : DEPatchPrototypeLayerGroup,
    };
    graphPrototypeReplacements = @ {
      @"origami.stopwatch" : @"builtin.stopwatch",
    };
  });
  NSString *replacementPrototype = nil;
  if (builtin == (DEIdentifier)diamond::engine::Builtin::TOUCHES && [prototype isEqualToString:@"builtin.trackpad"]) {
    // Some very old Touches patches have the Touches builtin but the Trackpad prototype,
    // so make sure to use the Touches prototype so that they are upgraded correctly.
    replacementPrototype = @"builtin.touches";
  } else if (isLayer) {
    replacementPrototype = layerPrototypeReplacements[prototype];
  } else {
    replacementPrototype = graphPrototypeReplacements[prototype];
  }
  return replacementPrototype ?: prototype;
}

D_EXTERN BOOL needsUpgradeWithPatch(DEPatchInstance *patch, DEPatchInstance *patchToUpgradeTo)
{
  return patchToUpgradeTo != nil && (![patch isPrototypicallyEqualIgnoringLayerHierarchy:patchToUpgradeTo]);
}

DEPatchInstance *copyPortInfo(DEPatchInstance *to, DEPatchInstance *from)
{
  // Helper Fn to copy editor data from one set of ports to the other
  using PortArray = NSArray<DEPortModel *>;
  PortArray * (^mapPorts)(PortArray *, PortArray *) = ^(PortArray *f, PortArray *t) {
    // Make an array to store the new ports
    NSMutableArray<DEPortModel *> *newPorts = [NSMutableArray new];
    // Enumerate all our new ports
    [t enumerateObjectsUsingBlock:^(DEPortModel *obj, NSUInteger idx, BOOL *stop) {
      // Find a corresponding old port (or the first if our count doesn't match)
      DEPortModel *fromPort = idx >= f.count ? f.firstObject : f[idx];
      // Mutate
      obj = [obj modelByApplyingEditorData:fromPort.editorData];
      obj = [obj modelWithName:fromPort.name];
      [newPorts addObject:obj];
    }];

    return newPorts;
  };

  // Remap using our helper Fn
  return [[to modelWithInputs:mapPorts(from.inputs, to.inputs)] modelWithOutputs:mapPorts(from.outputs, to.outputs)];
}

NSDictionary<NSNumber *, NSNumber *> *findChangedPortIdentifiersAfterUpgrade(NSArray<DEPortModel *> *oldPorts,
                                                                             NSArray<DEPortModel *> *newPorts)
{
  NSMutableSet<NSNumber *> *unmatchedOldPortIDs = [[oldPorts mapToSet:^id(DEPortModel *oldPort) {
    return @(oldPort.identifier);
  }] mutableCopy];

  NSMutableArray<DEPortModel *> *unmatchedNewPorts = [NSMutableArray array];
  for (DEPortModel *newPort in newPorts) {
    if ([unmatchedOldPortIDs containsObject:@(newPort.identifier)]) {
      // Same ID. Easy
      [unmatchedOldPortIDs removeObject:@(newPort.identifier)];
    } else {
      // Need to match based on tag / name later
      [unmatchedNewPorts addObject:newPort];
    }
  }

  if (unmatchedNewPorts.count == 0) {
    // Easy! We are finished. No ports changed identifiers
    return @ {};
  }

  // We must match the remaining ports based on name and/or tag
  NSArray<DEPortModel *> *unmatchedOldPorts = [oldPorts filter:^BOOL(DEPortModel *oldPort) {
    return [unmatchedOldPortIDs containsObject:@(oldPort.identifier)];
  }];

  return findChangedPortIdentifiersAfterUpgradeUsingTagAndName(unmatchedOldPorts, unmatchedNewPorts);
}

DEIdentifierMap DEBestGuessPortMappingBetween(id<DEPatchMain> old, id<DEPatchMain> newer)
{
  // start with a dictionary of that assumes no changes in ids
  NSMutableDictionary<NSNumber *, NSNumber *> *oldToNewInputIds =
    [NSMutableDictionary dictionaryWithCapacity:old.inputs.count];
  for (DEPortModel *port in old.inputs) {
    NSNumber *identifier = @(port.identifier);
    oldToNewInputIds[identifier] = identifier;
  }
  NSMutableDictionary<NSNumber *, NSNumber *> *oldToNewOutputIds =
    [NSMutableDictionary dictionaryWithCapacity:old.outputs.count];
  for (DEPortModel *port in old.outputs) {
    NSNumber *identifier = @(port.identifier);
    oldToNewOutputIds[identifier] = identifier;
  }

  // layer over it the changes
  [oldToNewInputIds addEntriesFromDictionary:findChangedPortIdentifiersAfterUpgrade(old.inputs, newer.inputs)];
  [oldToNewOutputIds addEntriesFromDictionary:findChangedPortIdentifiersAfterUpgrade(old.outputs, newer.outputs)];

  return ^(DEIdentifier oldIdentifier) {
    if (oldIdentifier == DEIdentifierInvalid) {
      return DEIdentifierInvalid;
    }
    NSNumber *oldId = @(oldIdentifier);
    NSNumber *newerId = oldToNewInputIds[oldId] ?: oldToNewOutputIds[oldId];
    return newerId.deIdentifierValue;
  };
}

#pragma mark - Helpers

typedef NSMutableDictionary<id, NSMutableArray<DEPortModel *> *> DEMutablePortsByKey;

// Ports *should* have distinct tags, but this is not guarranteed. So, we will put all tags
// with the same port identifier into an array inside a dictionary, so we can lookup first
// by tag match and then name match if there are multiple.
NS_INLINE DEMutablePortsByKey *portsByTag(NSArray<DEPortModel *> *ports)
{
  return [ports
         reduce:^id(DEMutablePortsByKey *byTag, DEPortModel *port, NSUInteger idx) {
           NSNumber *key = @(port.tag);

           NSMutableArray<DEPortModel *> *portsForTag = byTag[key];
           if (portsForTag == nil) {
             portsForTag = [NSMutableArray new];
             byTag[key] = portsForTag;
           }
           [portsForTag addObject:port];

           return byTag;
         }
    withInitial:[DEMutablePortsByKey dictionary]];
}

NS_INLINE NSString *portNameWithCategory(DEPortModel *port)
{
  return [(port.editorData.category ?: @"") stringByAppendingString:port.name ?: @""];
}

NS_INLINE DEMutablePortsByKey *portsByCategoryAndName(NSArray<DEPortModel *> *ports)
{
  return [ports
         reduce:^id(DEMutablePortsByKey *byTag, DEPortModel *port, NSUInteger idx) {
           NSString *key = portNameWithCategory(port);

           NSMutableArray<DEPortModel *> *portsForTag = byTag[key];
           if (portsForTag == nil) {
             portsForTag = [NSMutableArray new];
             byTag[key] = portsForTag;
           }
           [portsForTag addObject:port];

           return byTag;
         }
    withInitial:[DEMutablePortsByKey dictionary]];
}

// This function doesn't try to find ports which haven't changed identifiers. It just matches based on tag and name
NSDictionary<NSNumber *, NSNumber *> *
findChangedPortIdentifiersAfterUpgradeUsingTagAndName(NSArray<DEPortModel *> *oldPorts,
                                                      NSArray<DEPortModel *> *newPorts)
{
  NSMutableDictionary<NSNumber *, NSNumber *> *mapFromOldToNewIdentifiers = [NSMutableDictionary dictionary];

  // Find tagged ports in old
  DEMutablePortsByKey *taggedOld = portsByTag(oldPorts);
  DEMutablePortsByKey *byNameOld = portsByCategoryAndName(oldPorts);

  for (DEPortModel *newPort in newPorts) {
    __block DEPortModel *oldPort = nil;

    NSMutableArray<DEPortModel *> *possiblePortsByTag = taggedOld[@(newPort.tag)];
    NSMutableArray<DEPortModel *> *possiblePortsByName;
    if (NSString *newName = portNameWithCategory(newPort)) {
      possiblePortsByName = byNameOld[newName];
    }

    // See if we can find a match with the tag.
    if (newPort.tag != DEIdentifierInvalid) {
      if (possiblePortsByTag.count == 1) {
        // If there is only one old port with that tag, assume it is the same.
        oldPort = possiblePortsByTag.firstObject;
      } else if (possiblePortsByTag.count > 1) {
        // If there are multiple ports with that tag, then find the first that matches the name.
        oldPort =
          [possiblePortsByTag de_firstObjectPassingTest:^BOOL(DEPortModel *possiblePort, NSUInteger idx, BOOL *stop) {
            return [possiblePort.name isEqualToString:newPort.name];
          }];
      }
    }

    // If we couldn't find the port by its tag, try the name
    if (!oldPort && possiblePortsByName.count > 0) {
      if (possiblePortsByName.count == 1) {
        // If there is only one old port with that name, assume it is the same
        oldPort = possiblePortsByName.firstObject;
      } else if (possiblePortsByName.count > 1) {
        // If there is more than one, we cannot really know which one it is, but odds
        // are it will be in the same order, so use it.
        oldPort = possiblePortsByName.firstObject;
      }
    }

    if (oldPort) {
      // If we found this port we should remove it from the untagged old ports otherwise
      // we might add this port twice
      [possiblePortsByTag removeObject:oldPort];
      [possiblePortsByName removeObject:oldPort];

      mapFromOldToNewIdentifiers[@(oldPort.identifier)] = @(newPort.identifier);
    }
  }

  return mapFromOldToNewIdentifiers;
}

#pragma mark - Upgrade Categories

@implementation DEPortModel (UpgradeUtils)
- (BOOL)isPrototypicallyEqual:(DEPortModel *)other
{
  return other && self.tag == other.tag &&
    (self.name == other.name || (self.name.length == 0 && self.name.length == other.name.length) ||
     [self.name isEqualToString:other.name]) &&
    (self.typeInfo == other.typeInfo || [self.typeInfo isEqual:other.typeInfo]) &&
    (self.defaultValue == other.defaultValue || [self.defaultValue isEqualToDEValue:other.defaultValue]) &&
    (self.editorData == other.editorData || [self.editorData isPrototypicallyEqual:other.editorData]) &&
    (self.loopBehavior == other.loopBehavior);
}

- (BOOL)isKindOfEqual:(DEPortModel *)other
{
  return other && self.tag == other.tag && self.loopBehavior == other.loopBehavior &&
    self.virtualPortID == other.virtualPortID &&
    (self.name == other.name || (self.name.length == 0 && self.name.length == other.name.length) ||
     [self.name isEqualToString:other.name]) &&
    (self.typeInfo == other.typeInfo || [self.typeInfo isEqual:other.typeInfo]) &&
    (self.defaultValue == other.defaultValue || [self.defaultValue isEqual:other.defaultValue]) &&
    (self.editorData == other.editorData || [self.editorData isPrototypicallyEqual:other.editorData]) &&
    (self.loopBehavior == other.loopBehavior);
}

@end

/// This very loosely checks that the same dependencies exist to be able to detect an error
/// case where dependencies were removed from mains during an upgrade. This will not check
/// that those dependencies themselves are equal, just that we have all the same ones, recursively.
static BOOL hasSameDependencies(DEExternalComponent *a, DEExternalComponent *b)
{
  auto aDeps = a.directDependencies;
  auto bDeps = b.directDependencies;

  // If the count is different, then the deps are definitely different.
  if (aDeps.count != bDeps.count) {
    return NO;
  }

  // Same count, so check that each dep in a is also in b and that they are the same recursively.
  __block BOOL areSame = YES;
  [aDeps enumerateKeysAndObjectsUsingBlock:^(
           NSString *_Nonnull prototype, DEExternalComponent *_Nonnull aDep, BOOL *_Nonnull stop) {
    // Check if b also has the dependency and that dependency has the same dependencies recursively.
    auto bDep = bDeps[prototype];
    if (bDep == nil || !hasSameDependencies(aDep, bDep)) {
      areSame = NO;
      *stop = YES;
      return;
    }
  }];
  return areSame;
}

@implementation DEExternalComponent (UpgradeUtils)
- (BOOL)isKindOfEqual:(DEExternalComponent *)other
{
  if (self == other) {
    return YES;
  }
  if (![other isKindOfClass:[DEExternalComponent class]]) {
    return NO;
  }

  return other && (self.container == other.container || [self.container isKindOfEqual:other.container]) &&
    hasSameDependencies(self, other);
}

@end

@implementation DEComponentAndValues (UpgradeUtils)

static BOOL _ComponentAndValuesAlmostEqual(DEComponentAndValues *a, DEComponentAndValues *b, BOOL componentEqual)
{
  if (a == b) {
    return YES;
  }
  if (![a isKindOfClass:[DEComponentAndValues class]]) {
    return NO;
  }
  if (![b isKindOfClass:[DEComponentAndValues class]]) {
    return NO;
  }

  const BOOL preCheck = b && a && componentEqual &&
    (a.staticValues == b.staticValues || [a.staticValues isEqual:b.staticValues]) &&
    a.resources.count == b.resources.count;

  __block BOOL resourcesCheck = YES;
  if (preCheck) {
    [a.resources enumerateObjects:^(DEIdentifier identifier, DEResourceInfo *_Nonnull object, BOOL *_Nonnull stop) {
      if (b.resources[identifier] == nil) {
        resourcesCheck = NO;
        *stop = YES;
      }
    }];
  }

  return preCheck && resourcesCheck;
}

- (BOOL)isKindOfEqual:(DEComponentAndValues *)other
{
  return _ComponentAndValuesAlmostEqual(
    self, other, (self.component == other.component || [self.component isEqual:other.component]));
}

@end

@implementation DEPatchEditorData (UpgradeUtils)
- (BOOL)isPrototypicallyEqual:(DEPatchEditorData *)other
{
  // Don't consider: position, hidden, deleteWith, layerId, libraryInfo, selectedDevice because they're meant to be modified on the patch by the editor
  return self.inputCountMin == other.inputCountMin && self.inputCountMax == other.inputCountMax &&
    self.outputCountMin == other.outputCountMin && self.outputCountMax == other.outputCountMax &&
    self.javascriptAPIVersion == other.javascriptAPIVersion;
}

@end

@implementation DEPortEditorData (UpgradeUtils)
- (BOOL)isPrototypicallyEqual:(DEPortEditorData *)other
{
  // Don't consider: aspectRatioConstrained because they're meant to be modified on the patch by the editor
  return self.hidden == other.hidden && self.hiddenValue == other.hiddenValue &&
    (self.enumOptions == other.enumOptions || [self.enumOptions isEqualToArray:other.enumOptions]) &&
    self.passthroughForPortTag == other.passthroughForPortTag &&
    (self.about == other.about || [self.about isEqualToString:other.about]) &&
    (self.category == other.category || [self.category isEqualToString:other.category]) &&
    self.isVariant == other.isVariant && self.hasReference == other.hasReference &&
    self.referencePortTag == other.referencePortTag && self.hiddenName == other.hiddenName;
}

@end

@implementation DEPatchContainer (UpgradeUtils)

- (DEPatchContainer *)upgradeSubpatch:(DEPatchInstance *)existing
                     withPatchUpgrade:(DEPatchInstance *)newPatch
      upgradedWithExistingIdentifiers:(DEPatchInstance **)outUpgradedPatch
{
  DEPatchContainer *model = self;

  // Will upgrade INSIDE connections -- they should all still be valid since they came along with the new ports in the library patch
  DEPatchInstance *upgraded;
  if ([existing.prototype isEqualToString:DEPatchPrototypeJavascript] ||
      [existing.prototype isEqualToString:DEPatchPrototypeJavascriptExpression] ||
      [existing.prototype isEqualToString:DEPatchPrototypeShaderLayer]) {
    upgraded = [existing upgradeScriptPatchWithNewPrototype:newPatch];
  } else {
    upgraded = [existing updateToMatchPrototype:newPatch];
  }

  // Pass the patch out if needed
  if (outUpgradedPatch) {
    *outUpgradedPatch = upgraded;
  }

  // Note: When this runs it will validate connections on the OUTSIDE of the instance and remove any connections
  // that are to ports that were removed.
  return [model modelWithUpdate:upgraded];
}

@end

@implementation DEPatchInstance (UpgradeUtils)

- (BOOL)isPrototypicallyEqualIgnoringLayerHierarchy:(DEPatchInstance *)other
{
  if (!other) {
    return NO;
  }

  typedef BOOL (^DEEqualBlock)(id, id);
  typedef BOOL (^DEFilterBlock)(id);

  // Take isPrototypicallyEqual: and make it functional
  const DEEqualBlock compare = ^BOOL(id a, id b) {
    if (a == b) {
      return YES;
    }

    if ([a class] == [b class] && [a respondsToSelector:@selector(isPrototypicallyEqual:)]) {
      return [a isPrototypicallyEqual:b];
    }

    return NO;
  };

  // Only compare ports with tags that are also not auto-props.
  const DEFilterBlock comparablePort = ^BOOL(DEPortModel *p) {
    return p.tag != DEIdentifierInvalid && !p.editorData.virtualSublayerAutoProp;
  };

  // A JavaScript patch's ports are defined by the script file itself, so it doesn't make sense to compare
  // the them to determine whether the patch needs to be upgraded.
  if (![other.prototype isEqualToString:DEPatchPrototypeJavascript] &&
      ![other.prototype isEqualToString:DEPatchPrototypeJavascriptExpression] &&
      ![other.prototype isEqualToString:DEPatchPrototypeShaderLayer]) {
    if (![[self.inputs filter:comparablePort] isEqualToArray:[other.inputs filter:comparablePort]
                                              withComparator:compare]) {
      return NO;
    }
    if (![[self.outputs filter:comparablePort] isEqualToArray:[other.outputs filter:comparablePort]
                                               withComparator:compare]) {
      return NO;
    }
  }

  if (!compare(self.editorData, other.editorData)) {
    return NO;
  }

  return YES;
}

- (DEPatchInstance *)upgradeScriptPatchWithNewPrototype:(DEPatchInstance *)libraryPatch
{
  // This currently does nothing except change the version number and metadata.
  return [[self class] modelWithIdentifier:self.identifier
                                   builtin:libraryPatch.builtin
                                 prototype:libraryPatch.prototype
                        componentReference:libraryPatch.componentReference
                                      type:libraryPatch.type
                                      name:self.name
                                    inputs:self.inputs
                                   outputs:self.outputs
                                patchGraph:nil
                            layerHierarchy:nil
                                editorData:[self upgradeEditorData:libraryPatch.editorData]
                       replaceableBuiltins:nil
                          isPatchEphemeral:NO];
}

- (DEPatchInstance *)updateToMatchPrototype:(DEPatchInstance *)libraryPatch
{
  NSMutableDictionary<NSNumber *, NSNumber *> *changes = [NSMutableDictionary dictionary];

  // Add mapping from old libraryPatch to existing patch so connections are properly updated
  changes[@(libraryPatch.identifier)] = @(self.identifier);

  // Untagged ports are considered to be variable ports and are stuck on the end. Some patches with
  // variable ports (e.g. Option Switch) have tags on some variable ports and must ignore these tags.
  BOOL treatAllPortsAsUntagged = [self.prototype isEqualToString:DEPatchPrototypeOptionSwitch] ||
    [self.prototype isEqualToString:DEPatchPrototypeGradientBuilder];

  NSArray *inputs = [self.class _upgradePortArray:self.inputs
                                        withPorts:libraryPatch.inputs
                                    identifierMap:changes
                                    allowUntagged:libraryPatch.hasInputCountVariance
                          treatAllPortsAsUntagged:treatAllPortsAsUntagged];
  NSArray *outputs = [self.class _upgradePortArray:self.outputs
                                         withPorts:libraryPatch.outputs
                                     identifierMap:changes
                                     allowUntagged:libraryPatch.hasOutputCountVariance
                           treatAllPortsAsUntagged:treatAllPortsAsUntagged];

  DEPatchInstance *updated = self;

  // Now replace our subpatches with the library patches, inputs with upgraded inputs, etc
  DEPatchInstance *result =
    [[libraryPatch class] modelWithIdentifier:updated.identifier
                                      builtin:libraryPatch.builtin
                                    prototype:libraryPatch.prototype
                           componentReference:libraryPatch.componentReference
                                         type:libraryPatch.type
                                         name:updated.name
                                       inputs:inputs
                                      outputs:outputs
                                   patchGraph:nil
                               layerHierarchy:nil
                                   editorData:[updated upgradeEditorData:libraryPatch.editorData]
                          replaceableBuiltins:nil
                             isPatchEphemeral:NO];

  // Adjust input count so that naming will be updated if needed.
  if (libraryPatch.hasInputCountVariance) {
    result = [result modelByChangingInputPortCountTo:result.inputCountVariant];
  }
  if (libraryPatch.hasOutputCountVariance) {
    result = [result modelByChangingOutputPortCountTo:result.outputCountVariant];
  }

  return result;
}

// NOTE: This is meant to be similar to CompositionMigrationBuiltinLibraryVersion::_migrateEditorDataToLibraryEditorData()
// but that only handles builtins whereas this handles some editor data for components, too.
- (DEPatchEditorData *)upgradeEditorData:(DEPatchEditorData *)mainEditorData
{
  DEPatchEditorData *ours = self.editorData;
  if (ours == mainEditorData) {
    return ours; // Handles keeping nil if both nil
  }

  // NOTE: This is left using the full constructor instead of mutations to make sure that we
  // consider how any new properties should be used here. This determines what to keep of the
  // DEPatchEditorData on a patch being upgrade and what to replace with from the main.
  return [[DEPatchEditorData alloc] initWithPosition:ours.position
                                              hidden:ours.hidden
                                          deleteWith:ours.deleteWith
                                             layerId:ours.layerId
                                       inputCountMin:mainEditorData.inputCountMin
                                       inputCountMax:mainEditorData.inputCountMax
                                      outputCountMin:mainEditorData.outputCountMin
                                      outputCountMax:mainEditorData.outputCountMax
                                   unlinkedPrototype:mainEditorData.unlinkedPrototype
                         unlinkedComponentReferences:mainEditorData.unlinkedComponentReferences
                                         libraryInfo:mainEditorData.libraryInfo
                                 expandedLayerGroups:mainEditorData.expandedLayerGroups
                                expandedDataSections:mainEditorData.expandedDataSections
                                        lockedLayers:mainEditorData.lockedLayers
                           documentComponentOrdering:mainEditorData.documentComponentOrdering
                                      selectedDevice:mainEditorData.selectedDevice
                                 selectedDeviceColor:mainEditorData.selectedDeviceColor
                                javascriptAPIVersion:mainEditorData.javascriptAPIVersion
                                javascriptExpression:ours.javascriptExpression
                                    javascriptPrompt:ours.javascriptPrompt
                                        shaderPrompt:ours.shaderPrompt
                                         componentId:mainEditorData.componentId
                                       variableScope:mainEditorData.variableScope
                                    canvasEditorData:ours.canvasEditorData
                                 rasterizedHierarchy:ours.rasterizedHierarchy
                                     needsAutoLayout:ours.needsAutoLayout
                                   scriptingMetadata:ours.scriptingMetadata
                                         isGenerated:ours.isGenerated
                                    generationSource:ours.generationSource
                                generationIdentifier:ours.generationIdentifier
                                     fixedInputCount:mainEditorData.fixedInputCount];
}

// NOTE: This is meant to mirror CompositionMigrationBuiltinLibraryVersion::_migratePortsToLibraryPorts().
+ (NSArray *)_upgradePortArray:(NSArray *)oldPorts
                     withPorts:(NSArray *)newPorts
                 identifierMap:(NSMutableDictionary *)readMap
                 allowUntagged:(BOOL)allowUntaggedPorts
       treatAllPortsAsUntagged:(BOOL)treatAllPortsAsUntagged
{
  NSDictionary<NSNumber *, NSNumber *> *oldToNewPortIdentifiers =
    findChangedPortIdentifiersAfterUpgradeUsingTagAndName(oldPorts, newPorts);
  // Invert the lookup so it is from New -> Old
  NSMutableDictionary<NSNumber *, DEPortModel *> *newPortIdToOldPort = [NSMutableDictionary dictionary];
  for (DEPortModel *oldPort in oldPorts) {
    if (NSNumber *newPortId = oldToNewPortIdentifiers[@(oldPort.identifier)]) {
      newPortIdToOldPort[newPortId] = oldPort;
    }
  }

  // If we have a patch with variable ports, currently require them to be at the end. We can upgrade them by upgrading the fixed (tagged) ports then appending these at the end
  NSMutableArray<DEPortModel *> *nonTaggedOldMutablePorts = [[oldPorts filter:^BOOL(DEPortModel *port) {
    return treatAllPortsAsUntagged || port.tag == DEIdentifierInvalid;
  }] mutableCopy];

  // We want to keep any auto-prop ports and just add them back at the end.
  NSMutableArray<DEPortModel *> *autoPropPorts = [[oldPorts filter:^BOOL(DEPortModel *port) {
    return port.editorData.virtualSublayerAutoProp;
  }] mutableCopy];

  NSMutableArray<DEPortModel *> *upgradedPorts = [NSMutableArray array];
  for (DEPortModel *newPort in newPorts) {
    if (DEPortModel *oldPort = newPortIdToOldPort[@(newPort.identifier)]) {
      // If we found this port we should remove it from the untagged old ports
      // and auto prop ports, otherwise we might add this port twice.
      [nonTaggedOldMutablePorts removeObject:oldPort];
      [autoPropPorts removeObject:oldPort];

      DEPortModel *newPortWithOldIdentifier = [[DEPortModel alloc] initWithName:newPort.name
                                                                     identifier:oldPort.identifier
                                                                            tag:newPort.tag
                                                                       typeInfo:newPort.typeInfo
                                                                   defaultValue:newPort.defaultValue
                                                                     editorData:newPort.editorData
                                                                   loopBehavior:newPort.loopBehavior
                                                                  virtualPortID:newPort.virtualPortID];

      // Renaming the old port (will apply to connections later)
      readMap[@(newPort.identifier)] = @(oldPort.identifier);
      [upgradedPorts addObject:newPortWithOldIdentifier];
    } else {
      if (allowUntaggedPorts && newPort.tag == DEIdentifierInvalid) {
        // This new port is untagged. For patches with a variable number of ports, the variable ports are untagged. In those
        // cases, we always take the old untagged ports and throw away the new untagged ports
        continue;
      } else {
        [upgradedPorts addObject:newPort];
      }
    }
  }

  NSArray<DEPortModel *> *result = upgradedPorts;
  if (allowUntaggedPorts) {
    result = [result arrayByAddingObjectsFromArray:nonTaggedOldMutablePorts];
  }
  if (autoPropPorts.count) {
    result = [result arrayByAddingObjectsFromArray:autoPropPorts];
  }
  if ([result isEqualToArray:oldPorts]) {
    result = oldPorts;
  }
  return result;
}

@end
