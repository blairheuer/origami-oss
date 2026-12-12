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

#import "DEMCPChangesSinceTool.h"

#import <EditorLib/DEDocument.h>
#import <EditorLib/DEDocumentController.h>
#import <EditorLib/DEDocumentRegistry.h>
#import <EditorLib/DEDocumentStateAtRevision.h>
#import <EditorLib/DEModelController.h>
#import <EditorLib/DEModelController+ChangesSinceRevision.h>
#import <EditorMCP/DEMCPContainerRead.h>
#import <EditorMCP/DEMCPCurrentIdentifierNames.h>
#import <EditorMCP/DEMCPDocumentComponent.h>
#import <EditorMCP/DEMCPReadDelta.h>
#import <MCPServer/DEMCPToolResult.h>
#import <Model/DECompactIdentifierEntry.h>
#import <Model/DECompactIdentifierRegistry.h>
#import <Model/DEComposition.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPortModel.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSArray+DAdditions.h>

static NSString *const kDEMCPRootContainer = @"root";

NS_ASSUME_NONNULL_BEGIN

/// The root or a component of one version of the document.
D_FINAL_CLASS
@interface DEMCPVersionedContainer : NSObject
D_INIT_AND_NEW_UNAVAILABLE
- (instancetype)initWithContainer:(DEPatchContainer *)container external:(BOOL)external NS_DESIGNATED_INITIALIZER;
@property (nonatomic, readonly, strong) DEPatchContainer *container;
@property (nonatomic, readonly, assign) BOOL external;
@end

@implementation DEMCPVersionedContainer

- (instancetype)initWithContainer:(DEPatchContainer *)container external:(BOOL)external
{
  self = [super init];
  if (self) {
    _container = container;
    _external = external;
  }
  return self;
}

@end

static DEMCPVersionedContainer *_Nullable _containerNamed(NSString *name, DEComposition *composition)
{
  if ([name isEqualToString:kDEMCPRootContainer]) {
    return [[DEMCPVersionedContainer alloc] initWithContainer:composition.root external:NO];
  }
  DEMCPDocumentComponent *const component = [DEMCPDocumentComponent componentWithPrototype:name
                                                                               composition:composition];
  return component ? [[DEMCPVersionedContainer alloc] initWithContainer:component.component external:component.external]
                   : nil;
}

static BOOL _containerHasInputPortIn(DEPatchContainer *container, NSSet<NSNumber *> *portIDs)
{
  return portIDs.count > 0 && [container.patchGraph.patches any:^BOOL(DEPatchInstance *patch) {
           return [patch.inputs any:^BOOL(DEPortModel *port) {
             return [portIDs containsObject:@(port.identifier)];
           }];
         }];
}

@implementation DEMCPChangesSinceTool {
  DEDocumentController *_documentController;
}

- (instancetype)initWithDocumentController:(DEDocumentController *)documentController
{
  self = [super init];
  if (self) {
    _documentController = documentController;
  }
  return self;
}

- (NSString *)name
{
  return @"changes_since";
}

- (NSString *)toolDescription
{
  return @"Returns what changed in a document since a revision you hold.\n"
         @"\n"
         @"Reading the result:\n"
         @"- `resyncRequired`: the revision is too old to compare.\n"
         @"- An input changed to null is back at its default.\n"
         @"- `handles` and `resourceHandles`: ids that got longer, old to new.";
}

- (NSDictionary<NSString *, id> *)inputSchema
{
  return @{
    @"type" : @"object",
    @"properties" : @ {
      @"document" : @ {@"type" : @"string", @"description" : @"The `document` id from list_documents."},
      @"revision" : @ {@"type" : @"integer", @"description" : @"From your last read, changes_since or edit."},
      @"components" : @ {
        @"type" : @"array",
        @"items" : @ {@"type" : @"string"},
        @"description" :
          @"Every container you keep current. Defaults to root only; other changed components are only named in `otherChanges`.",
      },
    },
    @"required" : @[ @"document", @"revision" ],
  };
}

- (void)resultForArguments:(NSDictionary<NSString *, id> *)arguments completion:(DEMCPToolCompletion)completion
{
  DESafeCallBlock(completion, [self _resultForArguments:arguments]);
}

- (DEMCPToolResult *)_resultForArguments:(NSDictionary<NSString *, id> *)arguments
{
  NSString *const sessionIdentifier = DESafeString(arguments[@"document"]);
  if (!sessionIdentifier) {
    return [DEMCPToolResult errorWithMessage:@"Missing `document`. Call list_documents for the open documents."];
  }
  NSNumber *const revisionNumber = DESafeNumber(arguments[@"revision"]);
  if (!revisionNumber || revisionNumber.doubleValue < 0) {
    return
      [DEMCPToolResult errorWithMessage:@"Missing `revision`: pass the `revision` of your last read or changes_since."];
  }
  DEDocument *const document = DESafeCastToClass(
    [_documentController.documentRegistry documentForSessionIdentifier:sessionIdentifier], DEDocument);
  if (!document) {
    return [DEMCPToolResult
      errorWithMessage:[NSString stringWithFormat:@"Unknown document: %@. Call list_documents for the open documents.",
                                                  sessionIdentifier]];
  }

  NSArray<NSString *> *const components =
    [DESafeArray(arguments[@"components"]) ?: @[ kDEMCPRootContainer ] map:^id _Nullable(id name) {
      return DESafeString(name);
    }];
  NSMutableDictionary<NSString *, id> *const result = [NSMutableDictionary dictionaryWithObject:sessionIdentifier
                                                                                         forKey:@"document"];
  [result addEntriesFromDictionary:[[self class] changesSinceRevision:revisionNumber.unsignedLongLongValue
                                                           components:components
                                                      modelController:document.modelController]];
  return [DEMCPToolResult successWithJSONObject:result];
}

+ (NSDictionary<NSString *, id> *)changesSinceRevision:(uint64_t)revision
                                            components:(NSArray<NSString *> *)components
                                       modelController:(DEModelController *)modelController
{
  const uint64_t currentRevision = modelController.revision;
  if (revision == currentRevision) {
    return @{@"status" : @"upToDate", @"revision" : @(currentRevision)};
  }
  DEDocumentStateAtRevision *const state =
    revision < currentRevision ? [modelController documentStateAtRevision:revision] : nil;
  if (!state) {
    return @{@"status" : @"resyncRequired", @"revision" : @(currentRevision)};
  }

  NSOrderedSet<NSString *> *const requested = [NSOrderedSet orderedSetWithArray:components];
  DEComposition *const composition = modelController.composition;
  NSMutableDictionary<NSString *, id> *const containers = [NSMutableDictionary dictionary];
  for (NSString *name in requested) {
    DEMCPVersionedContainer *const before = _containerNamed(name, state.composition);
    DEMCPVersionedContainer *const after = _containerNamed(name, composition);
    if (before && after) {
      NSDictionary<NSString *, id> *const delta = [self _deltaFrom:before
                                                                to:after
                                                             state:state
                                                   modelController:modelController];
      if (delta.count > 0) {
        containers[name] = delta;
      }
    }
  }

  NSMutableDictionary<NSString *, id> *const result = [NSMutableDictionary dictionary];
  result[@"status"] = @"changes";
  result[@"fromRevision"] = @(revision);
  result[@"revision"] = @(currentRevision);
  result[@"containers"] = containers;
  NSDictionary<NSString *, NSString *> *const resourceHandles =
    [self _changedHandlesFrom:[modelController compactIdentifierRegistryForResourcesAtRevision:revision]
                           to:[modelController compactIdentifierRegistryForResources]
                         kind:DECompactIdentifierKindResource];
  if (resourceHandles.count > 0) {
    result[@"resourceHandles"] = resourceHandles;
  }
  [result addEntriesFromDictionary:[self _componentChangesFrom:state.composition
                                                            to:composition
                                                changedPortIDs:state.changedPortIDs
                                                     excluding:requested.set]];
  return result;
}

#pragma mark - Private

+ (NSDictionary<NSString *, id> *)_deltaFrom:(DEMCPVersionedContainer *)before
                                          to:(DEMCPVersionedContainer *)after
                                       state:(DEDocumentStateAtRevision *)state
                             modelController:(DEModelController *)modelController
{
  DEPatchContainer *const containerBefore = before.container;
  DEPatchContainer *const containerAfter = after.container;
  DECompactIdentifierRegistry *const currentNames =
    [modelController compactIdentifierRegistryForContainer:containerAfter];
  DECompactIdentifierRegistry *const earlierNames = [DECompactIdentifierRegistry newWithContainer:containerBefore];

  NSDictionary<NSNumber *, DEValue *> *const valuesBefore =
    [DEModelController staticPortValuesForContainer:containerBefore
                                        composition:state.composition
                                     documentValues:state.staticPortValues];
  NSDictionary<NSString *, id> *const readBefore =
    DEMCPReadContainer(containerBefore,
                       before.external,
                       [[DEMCPCurrentIdentifierNames alloc] initWithCurrent:currentNames earlier:earlierNames],
                       valuesBefore,
                       [modelController commentMembershipForContainer:containerBefore
                                                          composition:state.composition
                                                           portValues:valuesBefore],
                       modelController);
  NSDictionary<NSString *, id> *const readAfter =
    DEMCPReadContainer(containerAfter,
                       after.external,
                       currentNames,
                       [modelController staticPortValuesForContainer:containerAfter],
                       [modelController commentMembershipForContainer:containerAfter],
                       modelController);

  NSMutableDictionary<NSString *, id> *const delta = [DEMCPReadDelta(readBefore, readAfter) mutableCopy];
  NSDictionary<NSString *, NSString *> *const handles = [self _changedHandlesFrom:earlierNames
                                                                               to:currentNames
                                                                             kind:DECompactIdentifierKindPatch];
  if (handles.count > 0) {
    delta[@"handles"] = handles;
  }
  return delta;
}

/// The handles of `kind` an agent may hold from `earlier` whose compact string is different now (old → new).
+ (NSDictionary<NSString *, NSString *> *)_changedHandlesFrom:(DECompactIdentifierRegistry *)earlier
                                                           to:(DECompactIdentifierRegistry *)current
                                                         kind:(DECompactIdentifierKind)kind
{
  NSMutableDictionary<NSString *, NSString *> *const handles = [NSMutableDictionary dictionary];
  [earlier enumerateEntries:^(DECompactIdentifierEntry *entry, NSString *earlierString) {
    if (entry.kind != kind) {
      return;
    }
    NSString *const currentString = [current compactStringForIdentifier:entry.identifier];
    if (currentString && ![currentString isEqualToString:earlierString]) {
      handles[earlierString] = currentString;
    }
  }];
  return handles;
}

/// Components added and removed, and the changed containers outside `excluded`, by name only.
+ (NSDictionary<NSString *, id> *)_componentChangesFrom:(DEComposition *)compositionBefore
                                                     to:(DEComposition *)compositionAfter
                                         changedPortIDs:(NSSet<NSNumber *> *)changedPortIDs
                                              excluding:(NSSet<NSString *> *)excluded
{
  NSArray<DEMCPDocumentComponent *> *const before = [DEMCPDocumentComponent componentsOfComposition:compositionBefore];
  NSArray<DEMCPDocumentComponent *> *const after = [DEMCPDocumentComponent componentsOfComposition:compositionAfter];
  NSDictionary<NSString *, DEMCPDocumentComponent *> *const beforeByPrototype =
    [before indexBy:^id<NSCopying>(DEMCPDocumentComponent *documentComponent) {
      return documentComponent.component.prototype;
    }];
  NSSet<NSString *> *const prototypesAfter = [after mapToSet:^id(DEMCPDocumentComponent *documentComponent) {
    return documentComponent.component.prototype;
  }];

  NSArray<NSDictionary<NSString *, id> *> *const added =
    [after map:^id _Nullable(DEMCPDocumentComponent *documentComponent) {
      DEComponent *const component = documentComponent.component;
      return beforeByPrototype[component.prototype] ? nil
                                                    : @ {@"component" : component.prototype, @"name" : component.name};
    }];
  NSArray<NSString *> *const removed = [[beforeByPrototype.allKeys filter:^BOOL(NSString *prototype) {
    return ![prototypesAfter containsObject:prototype];
  }] sortedArrayUsingSelector:@selector(compare:)];

  const BOOL rootChanged = ![excluded containsObject:kDEMCPRootContainer] &&
    (compositionBefore.root != compositionAfter.root ||
     _containerHasInputPortIn(compositionAfter.root, changedPortIDs));
  NSArray<NSDictionary<NSString *, id> *> *const changedComponents =
    [after map:^id _Nullable(DEMCPDocumentComponent *documentComponent) {
      DEComponent *const component = documentComponent.component;
      DEComponent *const componentBefore = beforeByPrototype[component.prototype].component;
      const BOOL changed = componentBefore && ![excluded containsObject:component.prototype] &&
        (componentBefore != component || _containerHasInputPortIn(component, changedPortIDs));
      return changed ? @ {@"component" : component.prototype, @"name" : component.name} : nil;
    }];
  NSArray<NSDictionary<NSString *, id> *> *const otherChanges = rootChanged
    ? [@[ @{@"component" : kDEMCPRootContainer} ] arrayByAddingObjectsFromArray:changedComponents]
    : changedComponents;

  NSMutableDictionary<NSString *, id> *const result = [NSMutableDictionary dictionary];
  if (added.count > 0) {
    result[@"componentsAdded"] = added;
  }
  if (removed.count > 0) {
    result[@"componentsRemoved"] = removed;
  }
  if (otherChanges.count > 0) {
    result[@"otherChanges"] = otherChanges;
  }
  return result;
}

@end

NS_ASSUME_NONNULL_END
