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

#import "DEComponentPopoverMutationController.h"

#import <Common/OrigamiRemoteFileURL.h>
#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DEEditor.h>
#import <EditorLib/DEInsertionModel+Mutations.h>
#import <EditorLib/DEModelController.h>
#import <EditorLib/DEPatchContainer+ComponentMutations.h>
#import <EditorLib/DEPatchLibraryInfo.h>
#import <EditorUtils/DEEditorDefines.h>
#import <EditorUtils/DEPatchLayoutCoordinator.h>
#import <EngineTypeAdapter/objc_collections_interop.h>
#import <Model/DEComposition.h>
#import <Model/DEPatchEditorData+Mutations.h>
#import <Model/DEPatchEditorDataLibraryInfo.h>
#import <Model/DEPatchEditorDataLibraryInfoBuilder.h>
#import <Model/DEPatchEditorDataLibraryInfoExample.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel+Mutations.h>
#import <Model/DETypeInfo+Factories.h>
#import <Model/DETypeInfo+Mutations.h>
#import <Model/DETypeInfo+Utils.h>
#import <Model/DEValue+WireDefs.h>
#import <Utils/NSArray+DAdditions.h>
#import <Utils/NSMutableArray+DAdditions.h>
#import <diamond/foundation/layer_ports.h>

#import "DEComponentPopoverPortCreator.h"
#import "DEEditableComponentWrapper.h"

static const NSInteger kDEPortOffCenterDelta = 6;

@implementation DEComponentPopoverMutationController {
  NSHashTable<id<DEComponentPopoverMutationObserver>> *_observers;
  __weak DEEditor *_editor;
}

- (instancetype)initWithEditableComponent:(DEEditableComponentWrapper *)component editor:(DEEditor *)editor
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _currentComponent = component;
  _editor = editor;
  _observers = [NSHashTable weakObjectsHashTable];

  return self;
}

- (instancetype)initWithComponent:(DEComponent *)component editor:(DEEditor *)editor
{
  return [self initWithEditableComponent:[[DEEditableComponentWrapper alloc] initWithWithComponent:component
                                                                              customInsertionModel:nil]
                                  editor:editor];
}

- (void)setExampleForEditing:(DEPatchEditorDataLibraryInfoExample *)example
{
  _editingExample = example;
}

#pragma mark - Observation

- (void)addObserver:(id<DEComponentPopoverMutationObserver>)observer
{
  [_observers addObject:observer];
}

- (void)removeObserver:(id<DEComponentPopoverMutationObserver>)observer
{
  [_observers removeObject:observer];
}

- (void)_notifyObserversOfComponentChange:(DEEditableComponentWrapper *)wrapper
{
  auto insertionModel = [wrapper insertionModelFromCurrentComponent];
  for (id<DEComponentPopoverMutationObserver> obs in _observers.allObjects) {
    [obs componentPopoverDidMutateComponent:wrapper insertionModel:insertionModel];
  }
}

- (void)_notifyObserversOfReloadingData
{
  for (id<DEComponentPopoverMutationObserver> obs in _observers.allObjects) {
    [obs componentPopoverReloadData];
  }
}

- (void)_notifyObserversOfAddedInputPorts:(NSArray<DEPortModel *> *)addedInputPorts
{
  for (id<DEComponentPopoverMutationObserver> obs in _observers.allObjects) {
    [obs componentPopoverDidAddInputPorts:addedInputPorts];
  }
}

- (void)_notifyObserversOfAddedOutputPort:(NSArray<DEPortModel *> *)outputPorts
{
  for (id<DEComponentPopoverMutationObserver> obs in _observers.allObjects) {
    [obs componentPopoverDidAddOutputPorts:outputPorts];
  }
}

- (void)_notifyObserversOfPortChange:(DEPortModel *)newPort
{
  for (id<DEComponentPopoverMutationObserver> obs in _observers.allObjects) {
    [obs componentPopoverDidUpdatePortAfterMutations:newPort];
  }
}

- (void)_notifyObserversOfCategoryChange:(NSString *)newCategory
{
  for (id<DEComponentPopoverMutationObserver> obs in _observers.allObjects) {
    [obs componentPopoverDidChangeCategory:newCategory];
  }
}

- (void)_notifyObserversOfAddedExample:(DEPatchEditorDataLibraryInfoExample *)example
{
  for (id<DEComponentPopoverMutationObserver> obs in _observers.allObjects) {
    [obs componentPopoverDidAddExample:example];
  }
}

- (void)_updateCurrentComponent:(DEEditableComponentWrapper *)newComponent
{
  _currentComponent = newComponent;
}

#pragma mark - Mutation Helpers

- (DEInsertionModel *)insertionModelWithNewPatch:(DEComponent *)updatedPatch
                                          values:(NSDictionary<NSNumber *, DEValue *> *)values
{
  return [DEInsertionModel modelWithPatch:updatedPatch values:values];
}

- (void)_mutateLibraryInfo:(DEPatchEditorDataLibraryInfo * (^)(DEPatchEditorDataLibraryInfo *current))mutateFn
{
  DEPatchEditorData *editorData = _currentComponent.editorData;

  DEPatchEditorDataLibraryInfo *info = editorData.libraryInfo;
  DEPatchEditorDataLibraryInfo *updatedInfo = mutateFn(info);
  if (info == updatedInfo || [info isEqualTo:updatedInfo]) {
    return; // Skip if no change to library info.
  }

  editorData = [editorData modelWithLibraryInfo:updatedInfo];
  [self _updateCurrentComponent:[_currentComponent modelByApplyingEditorData:editorData]];
  [self _notifyObserversOfComponentChange:_currentComponent];
  [self _notifyObserversOfReloadingData];
}

- (void)_mutatePorts:(NSArray<DEPortModel *> *)ports withBlock:(DEPortModel * (^)(DEPortModel *current))editFn
{
  // Update inputs
  NSMutableArray<DEPortModel *> *updatedInputs = [NSMutableArray new];
  NSArray<DEPortModel *> *newInputs = [_currentComponent.visibleInputs map:^DEPortModel *(DEPortModel *port) {
    if ([ports containsObject:port]) {
      port = editFn(port);
      [updatedInputs addObject:port];
    }
    return port;
  }];

  // Update outputs
  NSMutableArray<DEPortModel *> *updatedOutputs = [NSMutableArray new];
  NSArray<DEPortModel *> *newOutputs = [_currentComponent.visibleOutputs map:^DEPortModel *(DEPortModel *port) {
    if ([ports containsObject:port]) {
      port = editFn(port);
      [updatedOutputs addObject:port];
    }
    return port;
  }];

  // Update component with new inputs/outputs if any were updated
  auto updatedComponent = _currentComponent;
  if (updatedInputs.count) {
    updatedComponent = [updatedComponent modelWithVisibleInputs:newInputs];
  }
  if (updatedOutputs.count) {
    updatedComponent = [updatedComponent modelWithVisibleOutputs:newOutputs];
  }

  // Propagate changes
  for (DEPortModel *updatedInput in updatedInputs) {
    [self syncBindingPatchWithUpdatedComponent:updatedComponent port:updatedInput];
  }
  for (DEPortModel *updatedOutput in updatedOutputs) {
    [self syncBindingPatchWithUpdatedComponent:updatedComponent port:updatedOutput];
  }
}

- (void)syncBindingPatchWithUpdatedComponent:(DEEditableComponentWrapper *)updatedComponent port:(DEPortModel *)newPort
{
  updatedComponent = [updatedComponent syncBindingPatch:newPort];
  // Update component with changes
  [self _updateCurrentComponent:updatedComponent];

  [self _notifyObserversOfComponentChange:_currentComponent];
  [self _notifyObserversOfPortChange:newPort];
}

- (void)_removePort:(DEPortModel *)port
{
  [self _updateCurrentComponent:[_currentComponent modelByDeletingPortAndPublishedPatch:port]];
  [self _notifyObserversOfComponentChange:_currentComponent];
}

- (void)_mutateExample:(DEPatchEditorDataLibraryInfoExample * (^)(DEPatchEditorDataLibraryInfoExample *current))editFn
{
  if (!_editingExample) {
    // Return early and warn if we try to mutate a example before the context has been set
    DEReportMustFix(
      @"No example context for editing. Call -setExampleForEditing first to setup the example editing context");
    return;
  }

  DEPatchEditorDataLibraryInfoExample *newExample = editFn(_editingExample);
  _editingExample = newExample;
  [self _mutateLibraryInfo:^DEPatchEditorDataLibraryInfo *(DEPatchEditorDataLibraryInfo *current) {
    BOOL changed = NO;
    NSMutableArray<DEPatchEditorDataLibraryInfoExample *> *mutableExamples = [current.embeddedExamples mutableCopy];
    NSArray<DEPatchEditorDataLibraryInfoExample *> *examples = current.embeddedExamples;
    NSUInteger index =
      [mutableExamples indexOfObjectPassingTest:^BOOL(
                         DEPatchEditorDataLibraryInfoExample *_Nonnull obj, NSUInteger idx, BOOL *_Nonnull stop) {
        return obj.identifier == newExample.identifier;
      }];
    if (index == NSNotFound) {
      DECReportMustFix(@"Could not find example by identifier.");
    } else if (index > mutableExamples.count) {
      DECReportMustFix(@"Attempting to replace example at invalid index: %lu.", (unsigned long)index);
    } else if (![newExample isEqual:mutableExamples[index]]) {
      [mutableExamples removeObjectAtIndex:index];
      [mutableExamples insertObject:newExample atIndex:index];
      examples = [mutableExamples copy];
      changed = YES;
    }
    return
      [[[[DEPatchEditorDataLibraryInfoBuilder patchEditorDataLibraryInfoFromExistingPatchEditorDataLibraryInfo:current]
        withUseNewDocumentation:current.useNewDocumentation || changed] withEmbeddedExamples:examples] build];
  }];
}

- (void)_removeExample:(DEPatchEditorDataLibraryInfoExample *)example
{
  [self _mutateLibraryInfo:^DEPatchEditorDataLibraryInfo *(DEPatchEditorDataLibraryInfo *current) {
    BOOL changed = NO;
    NSMutableArray<DEPatchEditorDataLibraryInfoExample *> *mutableExamples = [current.embeddedExamples mutableCopy];
    NSArray<DEPatchEditorDataLibraryInfoExample *> *examples = current.embeddedExamples;
    NSUInteger index =
      [mutableExamples indexOfObjectPassingTest:^BOOL(
                         DEPatchEditorDataLibraryInfoExample *_Nonnull obj, NSUInteger idx, BOOL *_Nonnull stop) {
        return [obj isEqual:example];
      }];
    if (index == NSNotFound) {
      DECReportMustFix(@"Could not find example by identifier.");
    } else if (index > mutableExamples.count) {
      DECReportMustFix(@"Attempting to remove example at invalid index: %lu.", (unsigned long)index);
    } else {
      [mutableExamples removeObjectAtIndex:index];
      examples = [mutableExamples copy];
      changed = YES;
    }
    return
      [[[[DEPatchEditorDataLibraryInfoBuilder patchEditorDataLibraryInfoFromExistingPatchEditorDataLibraryInfo:current]
        withUseNewDocumentation:current.useNewDocumentation || changed] withEmbeddedExamples:examples] build];
  }];
}

#pragma mark - Patch Mutations

- (void)mutateByUpdatingDocumentation:(NSString *)documentation
{
  [self _mutateLibraryInfo:^DEPatchEditorDataLibraryInfo *(DEPatchEditorDataLibraryInfo *current) {
    const BOOL changed = ![documentation isEqualToString:current.about];
    return
      [[[[DEPatchEditorDataLibraryInfoBuilder patchEditorDataLibraryInfoFromExistingPatchEditorDataLibraryInfo:current]
        withUseNewDocumentation:current.useNewDocumentation || changed] withAbout:documentation] build];
  }];
}

- (void)mutateByUpdatingLongFormDocumentation:(NSString *)details
{
  [self _mutateLibraryInfo:^DEPatchEditorDataLibraryInfo *(DEPatchEditorDataLibraryInfo *current) {
    const BOOL changed = details.length > 0;
    return
      [[[[DEPatchEditorDataLibraryInfoBuilder patchEditorDataLibraryInfoFromExistingPatchEditorDataLibraryInfo:current]
        withUseNewDocumentation:current.useNewDocumentation || changed] withDetails:details] build];
  }];
}

- (void)mutateByUpdatingExampleImagesSemaphore:(NSString *)exampleImagesSemaphore
{
  [self _mutateLibraryInfo:^DEPatchEditorDataLibraryInfo *(DEPatchEditorDataLibraryInfo *current) {
    const BOOL changed = exampleImagesSemaphore.length > 0;
    return
      [[[[DEPatchEditorDataLibraryInfoBuilder patchEditorDataLibraryInfoFromExistingPatchEditorDataLibraryInfo:current]
        withUseNewDocumentation:current.useNewDocumentation || changed]
        withExampleImagesSemaphore:exampleImagesSemaphore] build];
  }];
}

- (void)mutateByUpdatingName:(NSString *)name
{
  if ([_currentComponent.name isEqualToString:name]) {
    return; // Bail if name unchanged.
  }
  auto renamedComponent = [_currentComponent modelByChangingName:name composition:_editor.modelController.composition];
  [self _updateCurrentComponent:renamedComponent];
  [self _notifyObserversOfComponentChange:_currentComponent];
}

- (void)mutateByUpdatingPlatform:(NSString *)platform
{
  [self _mutateLibraryInfo:^DEPatchEditorDataLibraryInfo *(DEPatchEditorDataLibraryInfo *current) {
    return [[[DEPatchEditorDataLibraryInfoBuilder
      patchEditorDataLibraryInfoFromExistingPatchEditorDataLibraryInfo:current] withPlatform:platform] build];
  }];
}

- (void)mutateByUpdatingLibraryCategory:(NSString *)category
{
  [self _mutateLibraryInfo:^DEPatchEditorDataLibraryInfo *(DEPatchEditorDataLibraryInfo *current) {
    return [[[DEPatchEditorDataLibraryInfoBuilder
      patchEditorDataLibraryInfoFromExistingPatchEditorDataLibraryInfo:current] withCategory:category] build];
  }];
}

- (void)mutateByUsingNewDocumentation
{
  [self mutateByUpdatingUseNewDocumentation:YES];
}

- (void)mutateByUpdatingUseNewDocumentation:(BOOL)useNewDocumentation
{
  [self _mutateLibraryInfo:^DEPatchEditorDataLibraryInfo *(DEPatchEditorDataLibraryInfo *current) {
    return
      [[[DEPatchEditorDataLibraryInfoBuilder patchEditorDataLibraryInfoFromExistingPatchEditorDataLibraryInfo:current]
        withUseNewDocumentation:useNewDocumentation] build];
  }];
}

- (void)mutateByUpdatingDisableGeneratedPreviewImages:(BOOL)disableGeneratedPreviewImages
{
  [self _mutateLibraryInfo:^DEPatchEditorDataLibraryInfo *(DEPatchEditorDataLibraryInfo *current) {
    const BOOL changed = disableGeneratedPreviewImages;
    return
      [[[[DEPatchEditorDataLibraryInfoBuilder patchEditorDataLibraryInfoFromExistingPatchEditorDataLibraryInfo:current]
        withUseNewDocumentation:current.useNewDocumentation || changed]
        withDisableGeneratedPreviewImages:disableGeneratedPreviewImages] build];
  }];
}

- (void)mutateByUpdatingPreviewImagesDarkWash:(BOOL)previewImagesDarkWash
{
  [self _mutateLibraryInfo:^DEPatchEditorDataLibraryInfo *(DEPatchEditorDataLibraryInfo *current) {
    return
      [[[[DEPatchEditorDataLibraryInfoBuilder patchEditorDataLibraryInfoFromExistingPatchEditorDataLibraryInfo:current]
        withUseNewDocumentation:YES] withPreviewImagesDarkWash:previewImagesDarkWash] build];
  }];
}

- (void)mutateByUpdatingDefaultExampleImage:(DEValue *)value
{
  NSDictionary<NSString *, NSArray<NSNumber *> *> *exampleImages = nil;
  BOOL disableStylingPreviewImages = NO;
  if (value != nil && value.opaqueValue != DEIdentifierInvalid && value.type == DEValueType::IMAGE) {
    exampleImages = @{@"default" : @[ @(value.opaqueValue) ]};
    disableStylingPreviewImages = YES;
  }
  [self _mutateLibraryInfo:^DEPatchEditorDataLibraryInfo *(DEPatchEditorDataLibraryInfo *current) {
    return
      [[[[[DEPatchEditorDataLibraryInfoBuilder patchEditorDataLibraryInfoFromExistingPatchEditorDataLibraryInfo:current]
        withUseNewDocumentation:YES] withExampleImages:exampleImages]
        withDisableStylingPreviewImages:disableStylingPreviewImages] build];
  }];
}

- (void)mutateByDeletingPort:(DEPortModel *)port
{
  [self _removePort:port];
  [self _notifyObserversOfReloadingData];
}

- (CGPoint)_randomPositionOffCenterBy:(NSUInteger)points
{
  CGPoint position = [_editor.patchLayoutCoordinator centerInsertionPoint];
  NSInteger xDelta = arc4random_uniform(points + 1);
  NSInteger yDelta = arc4random_uniform(points + 1);

  yDelta *= arc4random_uniform(11) > 5 ? 1 : -1;
  xDelta *= arc4random_uniform(11) > 5 ? 1 : -1;

  position.x += xDelta;
  position.y += yDelta;

  // Make sure the position matches the grid.
  position = [_editor.patchLayoutCoordinator suggestPatchPosition:position];
  return position;
}

- (void)mutateByAddingPortsFromCreator:(id<DEComponentPopoverPortCreator>)creator
                               isInput:(BOOL)isInput
                              category:(NSString *)category
                   orderWithCategories:(NSArray<NSString *> *)orderedCategories
{
  // Grab a set of existing input port tags, so we can skip adding any that already exist.
  NSSet<NSNumber *> *existingPortTags;
  if (isInput) {
    existingPortTags = [_currentComponent.visibleInputs mapToSet:^NSNumber *(DEPortModel *input) {
      return @(input.tag);
    }];
  } else {
    existingPortTags = [_currentComponent.visibleOutputs mapToSet:^NSNumber *(DEPortModel *output) {
      return @(output.tag);
    }];
  }

  NSMutableArray<DEPortModel *> *addedPorts = [NSMutableArray array];
  NSArray<DEPortModel *> *ports = isInput ? creator.inputPortsToCreate : creator.outputPortsToCreate;

  for (NSUInteger i = 0; i < ports.count; ++i) {
    DEPortModel *p = ports[i];

    // Skip port if set and one already exists with the same tag.
    if (p.tag != 0 && [existingPortTags containsObject:@(p.tag)]) {
      continue;
    }
    if (category) {
      p = [p modelByApplyingEditorData:[p.editorData withCategory:category]];
    }

    // Compute a random position slightly off center.
    CGPoint portPosition = [self _randomPositionOffCenterBy:kDEPortOffCenterDelta];

    // Make sure we update this to be a unique identifier
    auto updatedComponent = [_currentComponent modelByAddingComponentPort:p atPosition:portPosition isInput:isInput];

    NSUInteger updatedPortCounts =
      isInput ? updatedComponent.visibleInputs.count : updatedComponent.visibleOutputs.count;
    NSUInteger currentPortCounts =
      isInput ? _currentComponent.visibleInputs.count : _currentComponent.visibleOutputs.count;
    if (updatedPortCounts > currentPortCounts) {
      DEPortModel *addedPort =
        isInput ? updatedComponent.visibleInputs.lastObject : updatedComponent.visibleOutputs.lastObject;
      if (addedPort) {
        [addedPorts addObject:addedPort];
      }
      [self _updateCurrentComponent:updatedComponent];
    }
  }

  if (addedPorts.count) {
    BOOL hasNotifiedObservers = NO;
    if (orderedCategories) {
      hasNotifiedObservers = [self mutatePortsByOrderingPortsByCategories:orderedCategories isInput:isInput];
    }
    if (!hasNotifiedObservers) {
      [self _notifyObserversOfComponentChange:_currentComponent];
    }

    if (isInput) {
      [self _notifyObserversOfAddedInputPorts:addedPorts];
    } else {
      [self _notifyObserversOfAddedOutputPort:addedPorts];
    }
  }
}

- (void)_processUpdatedComponentWithAddedPort:(DEEditableComponentWrapper *)updatedComponent isInput:(BOOL)isInput
{
  const NSUInteger updatedPortsCount =
    isInput ? updatedComponent.visibleInputs.count : updatedComponent.visibleOutputs.count;
  const NSUInteger currentPortsCount =
    isInput ? _currentComponent.visibleInputs.count : _currentComponent.visibleOutputs.count;
  if (updatedPortsCount == currentPortsCount) {
    DEReportMustFix(@"Failed to add port to component.");
    return;
  }

  DEPortModel *addedPort =
    isInput ? updatedComponent.visibleInputs.lastObject : updatedComponent.visibleOutputs.lastObject;
  [self _updateCurrentComponent:updatedComponent];

  [self _notifyObserversOfComponentChange:_currentComponent];

  if (isInput) {
    [self _notifyObserversOfAddedInputPorts:@[ addedPort ]];
  } else {
    [self _notifyObserversOfAddedOutputPort:@[ addedPort ]];
  }
}

- (void)mutateByAddingPorts:(NSArray<DEPortModel *> *)ports isInput:(BOOL)isInput
{
  NSMutableArray<DEPortModel *> *addedPorts = [NSMutableArray array];
  for (DEPortModel *port in ports) {
    const CGPoint saneInputPosition = [self _randomPositionOffCenterBy:kDEPortOffCenterDelta];
    auto updatedComponent = [_currentComponent modelByAddingComponentPort:port
                                                               atPosition:saneInputPosition
                                                                  isInput:isInput];

    const NSUInteger updatedPortsCount =
      isInput ? updatedComponent.visibleInputs.count : updatedComponent.visibleInputs.count;
    const NSUInteger currentPortsCount =
      isInput ? _currentComponent.visibleInputs.count : _currentComponent.visibleOutputs.count;
    if (updatedPortsCount == currentPortsCount) {
      DEReportWarning(@"Failed to add port to component.");
      continue;
    }

    DEPortModel *addedPort =
      isInput ? updatedComponent.visibleInputs.lastObject : updatedComponent.visibleOutputs.lastObject;
    if (addedPort) {
      [addedPorts addObject:addedPort];
    }
    [self _updateCurrentComponent:updatedComponent];
  }

  if (addedPorts.count) {
    [self _notifyObserversOfComponentChange:_currentComponent];

    if (isInput) {
      [self _notifyObserversOfAddedInputPorts:addedPorts];
    } else {
      [self _notifyObserversOfAddedOutputPort:addedPorts];
    }
  }
}

- (void)mutateByAddingOutputPort
{
  const CGPoint saneOutputPosition = [self _randomPositionOffCenterBy:kDEPortOffCenterDelta];
  auto updatedComponent = [_currentComponent modelByAddingComponentNewOutputAtPosition:saneOutputPosition];

  [self _processUpdatedComponentWithAddedPort:updatedComponent isInput:NO];
}

- (void)mutateByDeletingExample:(DEPatchEditorDataLibraryInfoExample *)example
{
  [self _removeExample:example];
  [self _notifyObserversOfReloadingData];
}

- (void)mutateByAddingExample
{
  __block DEPatchEditorDataLibraryInfoExample *newExample =
    [[DEPatchEditorDataLibraryInfoExample alloc] initWithIdentifier:DEIdentifierCreate()
                                                               name:@"Example"
                                                            heading:@""
                                                              image:nil
                                                               file:OrigamiRemoteFileURLStringWithPath(nil)
                                                              video:nil
                                                             poster:nil
                                                           cssCover:NO];
  [self _mutateLibraryInfo:^DEPatchEditorDataLibraryInfo *(DEPatchEditorDataLibraryInfo *current) {
    NSArray<DEPatchEditorDataLibraryInfoExample *> *examples;
    if (current.embeddedExamples.count) {
      examples = [current.embeddedExamples arrayByAddingObject:newExample];
    } else {
      examples = [NSArray arrayWithObject:newExample];
    }
    return
      [[[[DEPatchEditorDataLibraryInfoBuilder patchEditorDataLibraryInfoFromExistingPatchEditorDataLibraryInfo:current]
        withUseNewDocumentation:YES] withEmbeddedExamples:examples] build];
  }];
  [self _notifyObserversOfAddedExample:newExample];
}

- (void)mutateByUpdatingAliases:(NSArray<NSString *> *)aliases
{
  [self _mutateLibraryInfo:^DEPatchEditorDataLibraryInfo *(DEPatchEditorDataLibraryInfo *current) {
    return [[[DEPatchEditorDataLibraryInfoBuilder
      patchEditorDataLibraryInfoFromExistingPatchEditorDataLibraryInfo:current] withAliases:aliases] build];
  }];
}

#pragma mark - Reordering

- (void)mutateByMovingInputsFrom:(NSIndexSet *)fromIndexes to:(NSUInteger)toIndex
{
  [self _mutateByMovingPortsFrom:fromIndexes to:toIndex isInput:YES];
}

- (void)mutateByMovingOutputsFrom:(NSIndexSet *)fromIndexes to:(NSUInteger)toIndex
{
  [self _mutateByMovingPortsFrom:fromIndexes to:toIndex isInput:NO];
}

- (NSUInteger)_findRealPortIndexInCategory:(NSString *)category index:(NSUInteger)index isInput:(BOOL)isInput
{
  NSUInteger lastIndex = 0;

  BOOL (^isStringOrNilEqual)(NSString *) = ^BOOL(NSString *portCategory) {
    if (category == nil) {
      return portCategory == nil;
    } else {
      return [portCategory isEqualToString:category];
    }
  };

  NSUInteger portsInCategory = 0;
  NSArray<DEPortModel *> *ports = isInput ? _currentComponent.visibleInputs : _currentComponent.visibleOutputs;
  for (DEPortModel *port in ports) {
    if (isStringOrNilEqual(port.editorData.category)) {
      portsInCategory += 1;
    }
  }

  // categoryCounter is 0 based to match with the index, so we start with -1 for parity on port discovery.
  NSInteger categoryCounter = -1;
  for (int i = 0; i != ports.count; ++i) {
    DEPortModel *port = ports[i];
    if (isStringOrNilEqual(port.editorData.category)) {
      ++categoryCounter;
      lastIndex = i;
    }
    if (categoryCounter == index) {
      return i;
    }
  }
  return lastIndex + 1;
}

- (void)mutateByMovingPortsFromCategoryIndexes:(NSArray<DPair<NSString *, NSNumber *> *> *)sources
                                    toCategory:(NSString *)dest
                                 categoryIndex:(NSUInteger)destIndex
                                       isInput:(BOOL)isInput
{
  // Get the actual index in a flat map of ports for both source and dest
  NSMutableIndexSet *realSourceIndexes = [NSMutableIndexSet new];
  NSMutableArray<DEPortModel *> *portsToChangeCategory = [NSMutableArray new];
  for (DPair<NSString *, NSNumber *> *sourcePair in sources) {
    NSUInteger realSourceIndex = [self _findRealPortIndexInCategory:sourcePair.first
                                                              index:sourcePair.second.unsignedIntValue
                                                            isInput:isInput];
    [realSourceIndexes addIndex:realSourceIndex];
    if (![sourcePair.first isEqualToString:dest]) {
      DEPortModel *portToChange =
        isInput ? _currentComponent.visibleInputs[realSourceIndex] : _currentComponent.visibleOutputs[realSourceIndex];
      [portsToChangeCategory addObject:portToChange];
    }
  };
  NSUInteger realDestIndex = [self _findRealPortIndexInCategory:dest index:destIndex isInput:isInput];

  if (portsToChangeCategory.count) {
    [self mutatePorts:portsToChangeCategory byUpdatingCategory:dest notify:NO];
  }

  [self _mutateByMovingPortsFrom:[realSourceIndexes copy] to:realDestIndex isInput:isInput];
}

- (BOOL)mutatePortsByOrderingPortsByCategories:(NSArray<NSString *> *)categories isInput:(BOOL)isInput
{
  NSMutableArray<DEPortModel *> *mutablePorts =
    isInput ? [_currentComponent.visibleInputs mutableCopy] : [_currentComponent.visibleOutputs mutableCopy];
  [mutablePorts sortUsingComparator:^NSComparisonResult(DEPortModel *_Nonnull obj1, DEPortModel *_Nonnull obj2) {
    if (!obj1.editorData.category && !obj2.editorData.category) {
      return NSOrderedSame;
    } else if (!obj1.editorData.category) {
      return NSOrderedAscending;
    } else if (!obj2.editorData.category) {
      return NSOrderedDescending;
    } else {
      NSInteger priorityObj1 = [categories indexOfObject:obj1.editorData.category];
      NSInteger priorityObj2 = [categories indexOfObject:obj2.editorData.category];
      // If this is a new category, boot it to the bottom of the barrel
      if (priorityObj1 == NSNotFound && priorityObj2 == NSNotFound) {
        return NSOrderedSame;
      } else if (priorityObj1 == NSNotFound) {
        return NSOrderedDescending;
      } else if (priorityObj2 == NSNotFound) {
        return NSOrderedAscending;
      }

      if (priorityObj2 < priorityObj1) {
        return NSOrderedDescending;
      } else {
        return NSOrderedSame;
      }
    }
  }];

  BOOL portsDidReorder = NO;
  NSArray *currentComponentPorts = isInput ? _currentComponent.visibleInputs : _currentComponent.visibleOutputs;
  for (NSUInteger i = 0; i < currentComponentPorts.count; ++i) {
    if (currentComponentPorts[i] != mutablePorts[i]) {
      portsDidReorder = YES;
      break;
    }
  }
  if (!portsDidReorder) {
    return NO;
  }

  // Update the appropriate ports in the component
  auto updatedComponent = isInput ? [_currentComponent modelWithVisibleInputs:[mutablePorts copy]]
                                  : [_currentComponent modelWithVisibleOutputs:[mutablePorts copy]];
  [self _updateCurrentComponent:updatedComponent];

  // Propagate the change
  [self _notifyObserversOfComponentChange:_currentComponent];
  return YES;
}

- (void)_mutateByMovingPortsFrom:(NSIndexSet *)fromIndexes to:(const NSUInteger)toIndex isInput:(const BOOL)isInput
{
  // Get the appropriate port array as a mutable copy
  NSMutableArray<DEPortModel *> *mutablePorts;
  if (isInput) {
    mutablePorts = [_currentComponent.visibleInputs mutableCopy];
  } else {
    mutablePorts = [_currentComponent.visibleOutputs mutableCopy];
  }

  [mutablePorts moveObjectsFromIndexSet:fromIndexes toAboveIndex:toIndex];

  // Update the appropriate ports in the component
  DEEditableComponentWrapper *updatedComponent;
  if (isInput) {
    updatedComponent = [_currentComponent modelWithVisibleInputs:mutablePorts];
  } else {
    updatedComponent = [_currentComponent modelWithVisibleOutputs:mutablePorts];
  }
  [self _updateCurrentComponent:updatedComponent];

  // Propagate the change
  [self _notifyObserversOfComponentChange:_currentComponent];
}

- (void)mutateByMovingExampleFrom:(NSUInteger)fromIndex to:(NSUInteger)toIndex
{
  [self _mutateLibraryInfo:^DEPatchEditorDataLibraryInfo *(DEPatchEditorDataLibraryInfo *current) {
    NSMutableArray<DEPatchEditorDataLibraryInfoExample *> *mutableExamples = [current.embeddedExamples mutableCopy];
    NSArray<DEPatchEditorDataLibraryInfoExample *> *examples = current.embeddedExamples;
    DEPatchEditorDataLibraryInfoExample *example = mutableExamples[fromIndex];
    BOOL changed = NO;
    if (!example) {
      DECReportMustFix(@"Attempting to access example at invalid index: %lu.", (unsigned long)fromIndex);
    } else {
      [mutableExamples removeObjectAtIndex:fromIndex];
      if (toIndex > mutableExamples.count) {
        DECReportMustFix(@"Attempting to insert example outside bounds of array: %lu.", (unsigned long)toIndex);
      } else {
        [mutableExamples insertObject:example atIndex:toIndex];
        examples = [mutableExamples copy];
        changed = YES;
      }
    }
    return
      [[[[DEPatchEditorDataLibraryInfoBuilder patchEditorDataLibraryInfoFromExistingPatchEditorDataLibraryInfo:current]
        withUseNewDocumentation:current.useNewDocumentation || changed] withEmbeddedExamples:examples] build];
  }];
}

#pragma mark - Example Mutations

- (void)mutateExampleByUpdatingName:(NSString *)name
{
  [self _mutateExample:^DEPatchEditorDataLibraryInfoExample *(DEPatchEditorDataLibraryInfoExample *current) {
    return [[DEPatchEditorDataLibraryInfoExample alloc] initWithIdentifier:current.identifier
                                                                      name:name
                                                                   heading:current.heading
                                                                     image:current.image
                                                                      file:current.file
                                                                     video:current.video
                                                                    poster:current.poster
                                                                  cssCover:current.cssCover];
  }];
}

- (void)mutateExampleByUpdatingHeading:(NSString *)heading
{
  [self _mutateExample:^DEPatchEditorDataLibraryInfoExample *(DEPatchEditorDataLibraryInfoExample *current) {
    return [[DEPatchEditorDataLibraryInfoExample alloc] initWithIdentifier:current.identifier
                                                                      name:current.name
                                                                   heading:heading
                                                                     image:current.image
                                                                      file:current.file
                                                                     video:current.video
                                                                    poster:current.poster
                                                                  cssCover:current.cssCover];
  }];
}

- (void)mutateExampleByUpdatingVideo:(NSString *)video
{
  [self _mutateExample:^DEPatchEditorDataLibraryInfoExample *(DEPatchEditorDataLibraryInfoExample *current) {
    return [[DEPatchEditorDataLibraryInfoExample alloc] initWithIdentifier:current.identifier
                                                                      name:current.name
                                                                   heading:current.heading
                                                                     image:current.image
                                                                      file:current.file
                                                                     video:video
                                                                    poster:current.poster
                                                                  cssCover:current.cssCover];
  }];
}

- (void)mutateExampleByUpdatingFile:(NSString *)file
{
  [self _mutateExample:^DEPatchEditorDataLibraryInfoExample *(DEPatchEditorDataLibraryInfoExample *current) {
    return [[DEPatchEditorDataLibraryInfoExample alloc] initWithIdentifier:current.identifier
                                                                      name:current.name
                                                                   heading:current.heading
                                                                     image:current.image
                                                                      file:file
                                                                     video:current.video
                                                                    poster:current.poster
                                                                  cssCover:current.cssCover];
  }];
}

- (void)mutateExampleByUpdatingCssCover:(BOOL)cssCover
{
  [self _mutateExample:^DEPatchEditorDataLibraryInfoExample *(DEPatchEditorDataLibraryInfoExample *current) {
    return [[DEPatchEditorDataLibraryInfoExample alloc] initWithIdentifier:current.identifier
                                                                      name:current.name
                                                                   heading:current.heading
                                                                     image:current.image
                                                                      file:current.file
                                                                     video:current.video
                                                                    poster:current.poster
                                                                  cssCover:cssCover];
  }];
}

#pragma mark - Port Mutations

- (void)mutatePort:(DEPortModel *)port byUpdatingDocumentation:(NSString *)documentation
{
  [self _mutatePorts:@[ port ]
           withBlock:^DEPortModel *(DEPortModel *current) {
             return [current modelByApplyingEditorData:[current.editorData withAbout:documentation]];
           }];

  if (documentation.length > 0) {
    [self mutateByUsingNewDocumentation];
  }
}

- (void)mutatePort:(DEPortModel *)port byUpdatingName:(NSString *)name
{
  [self _mutatePorts:@[ port ]
           withBlock:^DEPortModel *(DEPortModel *current) {
             return [current modelWithName:name];
           }];
  [self _notifyObserversOfReloadingData];
}

- (void)mutatePorts:(NSArray<DEPortModel *> *)ports byUpdatingCategory:(NSString *)category notify:(BOOL)notify
{
  [self _mutatePorts:ports
           withBlock:^DEPortModel *(DEPortModel *current) {
             return [current modelByApplyingEditorData:[current.editorData withCategory:category.capitalizedString]];
           }];
  if (notify) {
    [self _notifyObserversOfReloadingData];
    [self _notifyObserversOfCategoryChange:category];
  }
}

- (void)mutatePort:(DEPortModel *)port byUpdatingTag:(DEIdentifier)tag
{
  [self _mutatePorts:@[ port ]
           withBlock:^DEPortModel *(DEPortModel *current) {
             return [current modelWithTag:tag];
           }];
}

- (void)mutatePort:(DEPortModel *)port bySettingDefaultValue:(DEValue *)value
{
  [self _mutatePorts:@[ port ]
           withBlock:^DEPortModel *(DEPortModel *current) {
             return [current modelWithDefaultValue:value];
           }];
}

- (void)mutatePort:(DEPortModel *)port byUpdatingType:(DETypeInfo *)typeInfo
{
  [self _mutatePorts:@[ port ]
           withBlock:^DEPortModel *(DEPortModel *current) {
             DEPortModel *newPort = [current modelWithTypeInfo:typeInfo];
             // We may have changed to a type that requires default enum options so set those here too
             // or clear out enum options that may no longer be relevant
             std::vector<std::string> enumOptions =
               diamond::engine::defaultEnumOptionsForTypeInfo(diamond::wireTypeInfoFromDETypeInfo(typeInfo));
             DEPortEditorData *ed = newPort.editorData ?: [DEPortEditorData defaultEditorData];
             ed = [ed withEnumOptions:diamond::NSArrayWriter(enumOptions, [](const std::string &s) {
                        return [[NSString alloc] initWithCString:s.c_str() encoding:NSUTF8StringEncoding];
                      })];
             return [newPort modelByApplyingEditorData:ed];
           }];
}

- (DEValue *)_defaultValue:(DEValue *)value afterBeingConstrained:(DETypeInfo *)typeInfo
{
  return [typeInfo valueAfterConstrainingToMinMax:value];
}

- (void)mutatePort:(DEPortModel *)port byUpdatingMinValue:(nullable DEValue *)minValue
{
  [self _mutatePorts:@[ port ]
           withBlock:^DEPortModel *(DEPortModel *current) {
             DETypeInfo *typeInfo = current.typeInfo;
             typeInfo = [typeInfo byChangingMinimumValue:minValue];
             // Make sure these changes also reflect in our default value
             current = [current modelWithDefaultValue:[self _defaultValue:current.defaultValue
                                                        afterBeingConstrained:typeInfo]];
             return [current modelWithTypeInfo:typeInfo];
           }];
}

- (void)mutatePort:(DEPortModel *)port byUpdatingMaxValue:(nullable DEValue *)maxValue
{
  [self _mutatePorts:@[ port ]
           withBlock:^DEPortModel *(DEPortModel *current) {
             DETypeInfo *typeInfo = current.typeInfo;
             typeInfo = [typeInfo byChangingMaximumValue:maxValue];
             // Make sure these changes also reflect in our default value
             current = [current modelWithDefaultValue:[self _defaultValue:current.defaultValue
                                                        afterBeingConstrained:typeInfo]];
             return [current modelWithTypeInfo:typeInfo];
           }];
}

- (void)mutatePort:(DEPortModel *)port byUpdatingEnumOptions:(NSArray<NSString *> *)options
{
  [self _mutatePorts:@[ port ]
           withBlock:^DEPortModel *(DEPortModel *current) {
             DEPortEditorData *ed = current.editorData ?: [DEPortEditorData defaultEditorData];
             ed = [ed withEnumOptions:options];
             return [current modelByApplyingEditorData:ed];
           }];
}

- (void)mutatePort:(DEPortModel *)port bySettingHideValue:(BOOL)hideValue
{
  [self _mutatePorts:@[ port ]
           withBlock:^DEPortModel *(DEPortModel *current) {
             DEPortEditorData *ed = current.editorData ?: [DEPortEditorData defaultEditorData];
             ed = [ed withHiddenValue:hideValue];
             return [current modelByApplyingEditorData:ed];
           }];
}

- (void)mutatePort:(DEPortModel *)port bySettingLoopBehavior:(DEPortLoopBehavior)loopBehavior
{
  [self _mutatePorts:@[ port ]
           withBlock:^DEPortModel *(DEPortModel *current) {
             return [current modelWithLoopBehavior:loopBehavior];
           }];
}

- (void)mutatePorts:(NSArray<DEPortModel *> *)ports bySettingLoopBehavior:(DEPortLoopBehavior)loopBehavior
{
  [self _mutatePorts:ports
           withBlock:^DEPortModel *(DEPortModel *current) {
             return [current modelWithLoopBehavior:loopBehavior];
           }];
}

@end
