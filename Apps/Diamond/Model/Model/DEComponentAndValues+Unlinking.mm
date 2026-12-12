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

#import "DEComponentAndValues+Unlinking.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Model/DComponentReference+Utils.h>
#import <Model/DEMainLookup.h>
#import <Model/DEModelUpgradeUtils.h>
#import <Model/DEPatchContainer+Upgrade.h>
#import <Model/DEPatchEditorData+Mutations.h>
#import <Model/DEPatchEditorDataLibraryInfo.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPatchModel+Utils.h>
#import <Model/DEPortModel.h>
#import <Model/DEPortValueReader.h>
#import <Model/DEValue.h>
#import <ModelSupport/DEModelHash.h>
#import <DiamondPreferences/DEPreferences.h>
#import <Utils/DDefines.h>
#import <Utils/NSDictionary+DAdditions.h>
#import <diamond/core/didentifier_component_mapping.h>

#import "DEPatchModel+Classifications.h"
#import "DEPatchModel+Search.h"

NS_ASSUME_NONNULL_BEGIN

@interface DECopyForUnlinkingResult ()
// here we store the unlink result of all the direct and transitive dependencies
@property (nonatomic, readonly, copy) NSDictionary<NSString *, DECopyForUnlinkingResult *> *unlinkedDependencies;
@end

@implementation DECopyForUnlinkingResult

- (instancetype)initWithOriginalComponent:(DEComponentAndValues *)originalComponent
                         unlinkedComponent:(DEComponentAndValues *)unlinkedComponent
                             identifierMap:(DEIdentifierMap)identifierMap
                      unlinkedDependencies:(NSDictionary<NSString *, DECopyForUnlinkingResult *> *)unlinkedDependencies
  dependenciesThatBecomeExternalComponents:
    (NSDictionary<NSString *, DEExternalComponent *> *)dependenciesThatBecomeExternalComponents
{
  DEReportMustFixIfNil(originalComponent, @"Expected `originalComponent` to be non-nil");
  DEReportMustFixIfNil(unlinkedComponent, @"Expected `unlinkedComponent` to be non-nil");
  DEReportMustFixIfNil(identifierMap, @"Expected `identifierMap` to be non-nil");
  DEReportMustFixIfNil(unlinkedDependencies, @"Expected `unlinkedDependencies` to be non-nil");
  DEReportMustFixIfNil(dependenciesThatBecomeExternalComponents,
                       @"Expected `dependenciesThatBecomeExternalComponents` to be non-nil");
  self = [super init];
  if (self) {
    _originalComponent = [originalComponent copy];
    _unlinkedComponent = [unlinkedComponent copy];
    _identifierMapFromPreviousMainToNewMain = [identifierMap copy];
    _unlinkedDependencies = [unlinkedDependencies copy];
    _dependenciesThatBecomeExternalComponents = [dependenciesThatBecomeExternalComponents copy];
  }
  return self;
}

- (id)copyWithZone:(nullable NSZone *)zone
{
  return self;
}

- (BOOL)isEqual:(id)object
{
  if (self == object) {
    return YES;
  }
  if (![object isKindOfClass:[DECopyForUnlinkingResult class]]) {
    return NO;
  }
  DECopyForUnlinkingResult *other = object;
  return DEModelObjectsEqual(_originalComponent, other->_originalComponent) &&
    DEModelObjectsEqual(_unlinkedComponent, other->_unlinkedComponent) &&
    DEModelObjectsEqual(_identifierMapFromPreviousMainToNewMain, other->_identifierMapFromPreviousMainToNewMain) &&
    DEModelObjectsEqual(_unlinkedDependencies, other->_unlinkedDependencies) &&
    DEModelObjectsEqual(_dependenciesThatBecomeExternalComponents, other->_dependenciesThatBecomeExternalComponents);
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, _originalComponent.hash);
  hash = DEModelHashCombine(hash, _unlinkedComponent.hash);
  hash = DEModelHashCombine(hash, [(id)_identifierMapFromPreviousMainToNewMain hash]);
  hash = DEModelHashCombine(hash, _unlinkedDependencies.hash);
  return DEModelHashCombine(hash, _dependenciesThatBecomeExternalComponents.hash);
}

- (NSString *)description
{
  return [NSString
    stringWithFormat:
      @"%@ - \n\t originalComponent: %@; \n\t unlinkedComponent: %@; \n\t identifierMapFromPreviousMainToNewMain: %@; \n\t unlinkedDependencies: %@; \n\t dependenciesThatBecomeExternalComponents: %@; \n",
      [super description],
      _originalComponent,
      _unlinkedComponent,
      _identifierMapFromPreviousMainToNewMain,
      _unlinkedDependencies,
      _dependenciesThatBecomeExternalComponents];
}

- (NSDictionary<NSString *, DEComponentAndValues *> *)dependenciesThatBecomeDocumentComponents
{
  NSMutableDictionary<NSString *, DEComponentAndValues *> *result = [NSMutableDictionary dictionary];
  for (DECopyForUnlinkingResult *unlinkedDep in _unlinkedDependencies.objectEnumerator) {
    result[unlinkedDep.unlinkedComponent.prototype] = unlinkedDep.unlinkedComponent;
  }
  return result;
}

@end

/**
 This class serves as a DEMainLookup for looking up mains inside an ExternalComponent.
 */
D_FINAL_CLASS
@interface DEMainLookupForExternalComponentMain : NSObject <DEMainLookup>

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithExternalComponentMain:(DEExternalComponent *)externalComponentMain;

@end

@implementation DEMainLookupForExternalComponentMain {
  DEExternalComponent *_externalComponentMain;
}

- (instancetype)initWithExternalComponentMain:(DEExternalComponent *)externalComponentMain
{
  self = [super init];
  if (self) {
    _externalComponentMain = externalComponentMain;
  }
  return self;
}

- (nullable DEComponentAndValues *)componentAndValuesForInstance:(nonnull DEComponentInstance *)componentInstance
{
  return _externalComponentMain.directDependencies[componentInstance.prototype];
}

- (nullable DEComponent *)componentForInstance:(nonnull DEComponentInstance *)componentInstance
{
  return _externalComponentMain.directDependencies[componentInstance.prototype].component;
}

@end

@implementation DEComponentAndValues (Unlinking)

- (DECopyForUnlinkingResult *)copyForUnlinkingWithName:(nullable NSString *)newName
{
  const DEIdentifier oldIdentifier = self.component.identifier;
  const DEIdentifier newMainIdentifier = DEIdentifierCreate();

  NSString *const oldPrototype = self.component.prototype;
  NSString *const newPrototype = self.isVirtualLayerComponent
    ? [DEComponent generateVirtualSublayerPrototypeWithIdentifier:newMainIdentifier]
    : [DEComponent generateComponentPrototypeWithIdentifier:newMainIdentifier];

  DComponentReference *const oldComponentReference = self.component.componentReference;
  DComponentReference *const newComponentReference =
    [DComponentReference componentReferenceForNewDocumentComponentMain];

  DEComponent *newPatch = self.component;
  newPatch = [newPatch modelByChangingPrototype:newPrototype];
  newPatch = [newPatch modelWithComponentReference:newComponentReference];
  if (newName) {
    newPatch = [newPatch modelByChangingName:newName];
  }
  // Add unlinked prototype and component reference to editor data.
  DEPatchEditorData *updatedEditorData = newPatch.editorData;
  updatedEditorData = [updatedEditorData withUnlinkedPrototype:oldPrototype];
  if (oldComponentReference.isValidComponentMainReference) {
    updatedEditorData = [updatedEditorData withUnlinkedComponentReference:oldComponentReference];
  } else {
    DEReportMustFix(@"Unable to store unlinked component reference. Maybe it just is not set on this component, yet.");
  }
  newPatch = [newPatch modelByApplyingEditorData:updatedEditorData];

  const DEIdentifierMap identifierMap =
    DEIdentifierMapForCopyingMainComponentToInstance(newMainIdentifier, oldIdentifier);
  DEComponent *const newMain = [newPatch copyByApplyingIdentifierMap:identifierMap];
  DIdentifierDictionary<DEValue *> *const newValues = remapPortValuesWithPreviousPatchGraph(
    self.staticValues,
    newPatch.patchGraph,
    identifierMap,
    oldIdentifier, // When unlinking, we want to make sure to update any layer identifiers that reference the old main...
    newMainIdentifier // to reference the new main.
  );

  DEComponentAndValues *const result = [[DEComponentAndValues alloc] initWithMain:newMain
                                                                     staticValues:newValues
                                                                        resources:self.resources];

  return [[DECopyForUnlinkingResult alloc] initWithOriginalComponent:self
                                                   unlinkedComponent:result
                                                       identifierMap:identifierMap
                                                unlinkedDependencies:@{}
                            dependenciesThatBecomeExternalComponents:@{}];
}

@end

@implementation DEExternalComponent (Unlinking)

- (DECopyForUnlinkingResult *)copyForUnlinkingWithName:(nullable NSString *)newName
{
  return [self _copyForUnlinkingWithName:newName globalUnlinkedDependenciesSoFar:[NSMutableDictionary dictionary]];
}

- (DECopyForUnlinkingResult *)_copyForUnlinkingWithName:(nullable NSString *)newName
                        globalUnlinkedDependenciesSoFar:
                          (NSMutableDictionary<NSString *, DECopyForUnlinkingResult *> *)globalUnlinkedDependenciesSoFar
{
  /**
   Say we have this scenario:
   Composition
    - Root:
      - 100, instance of FDS.NewsFeedStory
    - Document Components: []
    - External Components:
      - FDS.NewsFeedStory
        - directDependencies:
          - FDS.Button
            - directDependencies: []
          - com.facebook.local.PrivateFDSLocalComponent
            - directDependencies: []

   We want to unlink instance 100, which is an instance of the external component FDS.NewsFeedStory.

   The end result should be:
   Composition
    - Root:
      - 100, instance of com.facebook.local.NewsFeedStory
    - Document Components:
      - com.facebook.local.NewsFeedStory (unlinked from FDS.NewsFeedStory)
      - com.facebook.local.123123123 (from com.facebook.local.PrivateFDSLocalComponent)
    - External Components:
      - FDS.Button
        - dependencies: []

   In summary:
    - The external component became a document component (unlinked)
    - Dependencies of the external component become:
      - If those are public components -> external component
      - If those are private local components -> document components
   */

  /**
   This algorithm is recursive:
   - It traverses the dependency graph bottom-up (deepest/leaf deps first)
   - At each step, it unlinks all the local direct dependencies (which recurses the unlinking)
   - After all direct deps have been processed we unlink self
   - Then, all the instances of the unlinked deps get upgraded to the new unlinked main
   - We then bubble up:
     - The new unlinked self, which its unlinked deps upgraded
     - Any unlinked deps (direct and transitive)
     - Any external deps (direct and transitive)

   Note: The same dep can be visited more than once (use by many components), this ensures that we
     only unlink them once by using globalUnlinkedDependenciesSoFar
   */

  // Here we collect the unlinked dependencies of self, whether direct or transitive deps
  // for bubbling them up.
  // If we visit the same prototype twice (shared by two different components)
  // we only unlinking it twice
  NSMutableDictionary<NSString *, DECopyForUnlinkingResult *> *unlinkedDependenciesToBubbleUp =
    [NSMutableDictionary dictionary];
  // Here we collect the dependencies that remain unlinked, whether direct or transitive
  // for bubbling up.
  NSMutableDictionary<NSString *, DEExternalComponent *> *externalComponentsToBubbleUp =
    [NSMutableDictionary dictionary];

  for (DEExternalComponent *dep in self.directDependencies.objectEnumerator) {
    if (dep.isLocalComponent || dep.isVirtualLayerComponent) {
      // if this prototype has been visited unlinked already we use that
      DECopyForUnlinkingResult *unlinked = globalUnlinkedDependenciesSoFar[dep.prototype];
      if (!unlinked) {
        // otherwise, we recursively unlink this dependency
        unlinked = [dep _copyForUnlinkingWithName:nil globalUnlinkedDependenciesSoFar:globalUnlinkedDependenciesSoFar];
        globalUnlinkedDependenciesSoFar[dep.prototype] = unlinked;
      }

      // we bubble up this direct dependency
      unlinkedDependenciesToBubbleUp[dep.prototype] = unlinked;
      // all of its unlinked transitive dependencies
      [unlinkedDependenciesToBubbleUp addEntriesFromDictionary:unlinked.unlinkedDependencies];
      // and all of its external transitive dependencies
      [externalComponentsToBubbleUp addEntriesFromDictionary:unlinked.dependenciesThatBecomeExternalComponents];
    } else {
      // direct external dependencies bubble up as a whole and we don't recurse
      externalComponentsToBubbleUp[dep.prototype] = dep;
    }
  }

  // Now that all dependencies have been processed we can unlink self
  DECopyForUnlinkingResult *superResult = [super copyForUnlinkingWithName:newName];

  // Finally, all instances used in self of unlinked deps need to be upgraded
  // to the new unlinked main
  const id<DEMainLookup> mainLookupForSelf =
    [[DEMainLookupForExternalComponentMain alloc] initWithExternalComponentMain:self];
  DEComponentAndValues *upgraded = superResult.unlinkedComponent;
  for (DEExternalComponent *dep in self.directDependencies.objectEnumerator) {
    if (DECopyForUnlinkingResult *unlinkedDep = unlinkedDependenciesToBubbleUp[dep.prototype]) {
      upgraded = [upgraded upgradeAllComponentInstancesOfMain:unlinkedDep.originalComponent
                                                       toMain:unlinkedDep.unlinkedComponent
                              portMappingFromOldMainToNewMain:unlinkedDep.identifierMapFromPreviousMainToNewMain
                                                   mainLookup:mainLookupForSelf];
    }
  }

  return [[DECopyForUnlinkingResult alloc] initWithOriginalComponent:self
                                                   unlinkedComponent:upgraded
                                                       identifierMap:superResult.identifierMapFromPreviousMainToNewMain
                                                unlinkedDependencies:unlinkedDependenciesToBubbleUp
                            dependenciesThatBecomeExternalComponents:externalComponentsToBubbleUp];
}

@end

NS_ASSUME_NONNULL_END
