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

#import "DESystemPublishingComponentsViewController.h"

#import <ComponentLibraryPublishingModel/DEComponentPublishingSystemInfoModel+Mutations.h>
#import <ComponentLibraryPublishingModel/DESystemInfoDetailsModel.h>
#import <EditorLib/DEComposition+NewDocumentCreator.h>
#import <EditorLib/DEModelController.h>
#import <EditorLib/DEPatchLibrary.h>
#import <EditorLib/DEPatchView.h>
#import <EditorLib/DEPatchView+Utils.h>
#import <EditorLib/DEPatchViewLayout.h>
#import <EditorLib/DEPatchViewLayout+Utils.h>
#import <EditorLib/DEResourceManager.h>
#import <Model/DELayer.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DEPatchEditorData+Mutations.h>
#import <Model/DEPatchEditorDataLibraryInfo.h>
#import <Model/DEPatchEditorDataLibraryInfoBuilder.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEValueFormatter.h>
#import <Renderer/DRPreviewClientService.h>
#import <RendererBase/DRImage.h>
#import <Utils/NSDictionary+DAdditions.h>
#import <Utils/NSSet+DAdditions.h>

#import "DEComponentPublishingCollectionViewCategoryItem.h"
#import "DEComponentPublishingCollectionViewItem.h"
#import "DEComponentPublishingSheetViewModel.h"
#import "DEEditor.h"
#import "DEInsertionModel+Mutations.h"
#import "DEPatchInfoDescriptionParser.h"
#import "DESystemPublishingComponentsView.h"
#import "NSViewController+DEAnalytics.h"

@interface DESystemPublishingComponentsViewController () <DEComponentPublishingCollectionViewItemDelegate,
                                                          DEComponentPublishingDetailsViewDelegate,
                                                          DEPatchInfoDescriptionParserDelegate,
                                                          NSCollectionViewDelegate,
                                                          NSCollectionViewDataSource,
                                                          DEPatchViewDelegate>

@end

@implementation DESystemPublishingComponentsViewController {
  __weak DEModelController *_modelController;

  DRPreviewClientService *_previewClientService;
  NSMutableSet<DEComponent *> *_components;

  NSCollectionView *_collectionView;
  DEComponentPublishingDetailsView *_detailsView;
  DESystemPublishingComponentsView *_mainView;
  DEComponentPublishingSheetViewModel *_viewModel;
  DEPatchInfoDescriptionParser *_parser;

  NSMutableSet<DEComponent *> *_selectedComponents;
  BOOL _editedComponentInfo;
  DEPatchViewLayout *_patchViewLayout;

  BOOL _isNewSystem;
}

- (instancetype)initWithDelegate:(id<DESystemPublishingWizardStepDelegate>)delegate
                 modelController:(DEModelController *)modelController
                     isNewSystem:(BOOL)isNewSystem
{
  self = [super initWithDelegate:delegate];
  if (!self) {
    return nil;
  }

  _modelController = modelController;
  self.title = NSLocalizedString(@"Step 2", @"Components tab title for System publishing wizard");

  NSArray<DEComponent *> *nonVirtualPatches =
    [_modelController.composition.documentComponents filter:^BOOL(DEComponent *obj) {
      return !obj.isVirtualLayer;
    }].allObjects;
  NSArray<DEComponent *> *sortedPatches =
    [nonVirtualPatches sortedArrayUsingComparator:^NSComparisonResult(DEComponent *obj1, DEComponent *obj2) {
      return [obj1.name compare:obj2.name];
    }];
  _components = [NSMutableSet setWithArray:sortedPatches];

  _isNewSystem = isNewSystem;

  // Create the set of selected components using the prototypes from the components in the model
  // and the current components in the document, so that it has the updated model, if any, as this
  // uses pointer equality to add/remove objects from the set.
  _selectedComponents = [NSMutableSet new];
  for (DEComponent *previousComponent in _modelController.systemInfoModel.components) {
    if (DEComponent *currentComponent =
          [_modelController.composition documentComponentWithPrototype:previousComponent.prototype]) {
      [_selectedComponents addObject:currentComponent];
    }
  }

  return self;
}

- (void)viewDidLoad
{
  [super viewDidLoad];
  NSCollectionViewFlowLayout *collectionViewLayout = [NSCollectionViewFlowLayout new];
  collectionViewLayout.minimumLineSpacing = 0.;
  collectionViewLayout.headerReferenceSize = NSMakeSize(kDECollectionViewWidth, kDECollectionViewItemHeight);
  collectionViewLayout.sectionInset = NSEdgeInsetsMake(0, 0, 0, 0);
  collectionViewLayout.sectionHeadersPinToVisibleBounds = YES;
  _collectionView = [NSCollectionView new];
  _collectionView.collectionViewLayout = collectionViewLayout;
  _collectionView.focusRingType = NSFocusRingTypeNone;
  _collectionView.allowsMultipleSelection = NO;
  _collectionView.allowsEmptySelection = NO;
  _collectionView.selectable = YES;
  _collectionView.backgroundColors = @[ [NSColor clearColor] ];
  _collectionView.delegate = self;
  _collectionView.dataSource = self;
  [_collectionView registerClass:DEComponentPublishingCollectionViewCategoryItem.class
      forSupplementaryViewOfKind:NSCollectionElementKindSectionHeader
                  withIdentifier:DEComponentPublishingCollectionViewCategoryItemIdentifier];
  [_collectionView registerClass:DEComponentPublishingCollectionViewItem.class
           forItemWithIdentifier:DEComponentPublishingCollectionViewItemIdentifier];

  _detailsView = [[DEComponentPublishingDetailsView alloc] initWithDelegate:self];

  _mainView = [[DESystemPublishingComponentsView alloc] initWithCollectionView:_collectionView
                                                                   detailsView:_detailsView];
  [self.root addChild:[DYNode newWithView:_mainView]];

  // set up the view model
  _viewModel = [[DEComponentPublishingSheetViewModel alloc] initWithComponents:_components.copy];

  // start with everything selected if selectedComponents was nil
  if (_selectedComponents.count == 0) {
    _selectedComponents = [NSMutableSet setWithSet:_components];
  }
  [_mainView setSelectedComponentCount:_selectedComponents.count];

  _parser = [DEPatchInfoDescriptionParser new];
  [_parser setDelegate:self];

  _previewClientService = [DRPreviewClientService new];
  _editedComponentInfo = NO;
}

- (void)viewDidAppear
{
  [super viewDidAppear];
  // this is a workaround to a bug where the first item appears selected, but the collection itself doesn't have the selection state stored
  // which means clicking on another item would show two items selected in the collection
  NSIndexPath *indexPath = [NSIndexPath indexPathForItem:0 inSection:1];
  [_collectionView selectItemsAtIndexPaths:[NSSet setWithObject:indexPath]
                            scrollPosition:NSCollectionViewScrollPositionBottom];
  [self collectionView:_collectionView didSelectItemsAtIndexPaths:[NSSet setWithObject:indexPath]];
}

#pragma mark - NSCollectionViewDelegate

- (NSSet<NSIndexPath *> *)collectionView:(NSCollectionView *)collectionView
           shouldSelectItemsAtIndexPaths:(NSSet<NSIndexPath *> *)indexPaths
{
  return indexPaths;
}

- (void)collectionView:(NSCollectionView *)collectionView didSelectItemsAtIndexPaths:(NSSet<NSIndexPath *> *)indexPaths
{
  // force saving any changes for the current component before swapping
  [_detailsView clearFocus];

  if (DEComponent *component = [_viewModel itemForIndexPath:indexPaths.anyObject]) {
    _detailsView.item = component;
    [self _generatePreviewForComponent:component];
  }
}

- (void)_generatePreviewForComponent:(DEComponent *)component
{
  // clear out any current image
  [_detailsView setNSImage:nil];

  if (component.type == DEPatchTypeLayer) {
    [self _generatePreviewForLayerComponent:component];
  } else {
    [self _generatePreviewForPatchComponent:component];
  }
}

- (void)_generatePreviewForLayerComponent:(DEComponent *)component
{
  // clear out any current image
  [_detailsView setNSImage:nil];

  DEComponentAndValues *componentAndValues =
    [_modelController documentComponentAndValuesForPrototype:component.prototype];
  NSDictionary<NSString *, DEComponent *> *localDependencies;
  NSDictionary<NSString *, DEExternalComponent *> *externalDependencies;
  [_modelController.composition collectDirectAndTransitiveDependenciesOfComponentWithPrototype:component.prototype
                                                                             localDependencies:&localDependencies
                                                                          externalDependencies:&externalDependencies];

  NSDictionary<NSString *, DEComponentAndValues *> *localDependenciesWithValues = [localDependencies
    mapObjects:^DEComponentAndValues *(__unused NSString *key, DEComponent *value, __unused BOOL *stop) {
      return [self->_modelController documentComponentAndValuesForPrototype:value.prototype];
    }];
  DEExternalComponent *const externalComponent =
    [[DEExternalComponent alloc] initWithContainer:componentAndValues
                                 localDependencies:localDependenciesWithValues
                              externalDependencies:externalDependencies];

  NSDictionary<NSString *, NSArray<NSNumber *> *> *const exampleImages = component.editorData.libraryInfo.exampleImages;
  if (NSArray<NSNumber *> *const defaultExampleImages = exampleImages[@"default"]; defaultExampleImages.count > 0) {
    // If the component has a default example image, then show that as the preview.
    [self _generatePreviewForLayerComponentWithExampleImage:defaultExampleImages.lastObject.deIdentifierValue
                                          externalComponent:externalComponent];
  } else {
    // Otherwise, generate a preview.
    [self _generatePreviewForLayerComponentWithPreviewClientService:externalComponent];
  }
}

- (void)_generatePreviewForLayerComponentWithExampleImage:(DEIdentifier)exampleImageID
                                        externalComponent:(DEExternalComponent *)externalComponent
{
  auto __weak weakSelf = self;
  [_modelController.resourceManager
    asyncImageForResourceID:exampleImageID
                previewType:DEResourceManagerImagePreviewTypeFull
       mainThreadCompletion:^(NSImage *_Nullable image) {
         if (image) {
           // Success, use image.
           [weakSelf _updatePreviewWithImage:image];
         } else {
           // Failure, fallback to generated preview.
           [weakSelf _generatePreviewForLayerComponentWithPreviewClientService:externalComponent];
         }
       }];
}

- (void)_generatePreviewForLayerComponentWithPreviewClientService:(DEExternalComponent *)externalComponent
{
  auto __weak weakSelf = self;
  [_previewClientService previewComponent:externalComponent
                                   device:_modelController.device
                               completion:^(NSData *_Nullable data) {
                                 if (NSImage *image = [[NSImage alloc] initWithData:data]) {
                                   dispatch_async(dispatch_get_main_queue(), ^{
                                     [weakSelf _updatePreviewWithImage:image];
                                   });
                                 }
                               }];
}

- (void)_generatePreviewForPatchComponent:(DEComponent *)component
{
  DEPatchInstance *patch = [component newInstanceWithIdentifier:DEIdentifierCreate()];
  const Class layoutClass = [DEPatchViewLayout layoutForPatch:patch];
  _patchViewLayout = [[layoutClass alloc] initWithPatch:patch
                                                 origin:NSZeroPoint
                                                   size:CGSizeZero
                                                  title:component.name
                                               subtitle:nil
                                               typeName:nil
                                          prototypeName:nil
                                         layoutDelegate:nil];

  DEPatchView *patchView = [DEPatchView getViewForPatch:patch
                                               delegate:self
                                        modelController:_modelController
                                         valueFormatter:[DEValueFormatter new]
                                        resourceManager:_modelController.resourceManager];
  patchView.contentsScale = [[NSScreen mainScreen] backingScaleFactor];
  NSImage *componentImage = [patchView imageRepresentation];
  [_detailsView setNSImage:componentImage];
}

- (void)_updatePreviewWithImage:(NSImage *)image
{
  [_detailsView setNSImage:image];
}

#pragma mark - NSCollectionViewDelegateFlowLayout

- (CGSize)collectionView:(NSCollectionView *)collectionView
                  layout:(NSCollectionViewLayout *)collectionViewLayout
  sizeForItemAtIndexPath:(NSIndexPath *)indexPath
{
  return CGSizeMake(kDECollectionViewWidth, kDECollectionViewItemHeight);
}

#pragma mark - NSCollectionViewDataSource

- (nonnull NSCollectionViewItem *)collectionView:(nonnull NSCollectionView *)collectionView
             itemForRepresentedObjectAtIndexPath:(nonnull NSIndexPath *)indexPath
{
  DEComponentPublishingCollectionViewItem *cell = (DEComponentPublishingCollectionViewItem *)[collectionView
    makeItemWithIdentifier:DEComponentPublishingCollectionViewItemIdentifier
              forIndexPath:indexPath];
  if (DEComponent *component = [_viewModel itemForIndexPath:indexPath]) {
    cell.item = component;
    cell.delegate = self;
    [cell setTitleText:component.name];
    [cell setCheckboxChecked:[_selectedComponents containsObject:component]];
  }
  return cell;
}

- (NSView *)collectionView:(NSCollectionView *)collectionView
  viewForSupplementaryElementOfKind:(NSCollectionViewSupplementaryElementKind)kind
                        atIndexPath:(NSIndexPath *)indexPath
{
  if ([kind isEqual:NSCollectionElementKindSectionHeader]) {
    DEComponentPublishingCollectionViewCategoryItem *header =
      (DEComponentPublishingCollectionViewCategoryItem *)[collectionView
        makeSupplementaryViewOfKind:NSCollectionElementKindSectionHeader
                     withIdentifier:DEComponentPublishingCollectionViewCategoryItemIdentifier
                       forIndexPath:indexPath];
    [header setTitleText:[_viewModel sectionForIndexPath:indexPath]];
    [header setIsSection:[_viewModel isIndexPathAHeaderSection:indexPath]];
    return header;
  } else {
    return [collectionView makeSupplementaryViewOfKind:kind
                                        withIdentifier:DEComponentPublishingCollectionViewCategoryItemIdentifier
                                          forIndexPath:indexPath];
  }
}

- (NSInteger)numberOfSectionsInCollectionView:(nonnull NSCollectionView *)collectionView
{
  return [_viewModel numberOfSections];
}

- (NSInteger)collectionView:(nonnull NSCollectionView *)collectionView numberOfItemsInSection:(NSInteger)section
{
  return [_viewModel numberOfItemsInSection:section];
}

#pragma mark - DEComponentPublishingCollectionViewItemDelegate

- (void)checkboxChanged:(BOOL)selected forItem:(DEComponent *)item
{
  if (selected) {
    [_selectedComponents addObject:item];
  } else {
    [_selectedComponents removeObject:item];
  }
  [_mainView setSelectedComponentCount:_selectedComponents.count];

  const BOOL hasValidContent = [self hasValidContent];
  [self.delegate stepViewController:self wantsToToggleActionButtonState:hasValidContent];
}

#pragma mark - DEComponentPublishingDetailsViewDelegate

- (void)componentPublishingDetailsView:(DEComponentPublishingDetailsView *)detailsView
                        didSetCategory:(NSString *)category
                               forItem:(DEComponent *)item
{
  DEPatchEditorData *editorData = item.editorData;
  DEPatchEditorDataLibraryInfo *info = editorData.libraryInfo;

  DEPatchEditorDataLibraryInfo *updatedInfo = [[[DEPatchEditorDataLibraryInfoBuilder
    patchEditorDataLibraryInfoFromExistingPatchEditorDataLibraryInfo:info] withCategory:category] build];

  [self _replaceOldLibraryInfo:info withNewLibraryInfo:updatedInfo forItem:item];
}

- (void)componentPublishingDetailsView:(DEComponentPublishingDetailsView *)detailsView
                     didSetDescription:(NSString *)description
                               forItem:(DEComponent *)item
{
  DEPatchEditorData *editorData = item.editorData;
  DEPatchEditorDataLibraryInfo *info = editorData.libraryInfo;

  DEPatchEditorDataLibraryInfo *updatedInfo = [[[DEPatchEditorDataLibraryInfoBuilder
    patchEditorDataLibraryInfoFromExistingPatchEditorDataLibraryInfo:info] withAbout:description] build];

  [self _replaceOldLibraryInfo:info withNewLibraryInfo:updatedInfo forItem:item];
}

- (void)componentPublishingDetailsView:(DEComponentPublishingDetailsView *)detailsView
                        didSetKeywords:(NSArray<NSString *> *)keywords
                               forItem:(DEComponent *)item
{
  DEPatchEditorData *editorData = item.editorData;
  DEPatchEditorDataLibraryInfo *info = editorData.libraryInfo;

  DEPatchEditorDataLibraryInfo *updatedInfo = [[[DEPatchEditorDataLibraryInfoBuilder
    patchEditorDataLibraryInfoFromExistingPatchEditorDataLibraryInfo:info] withAliases:keywords] build];

  [self _replaceOldLibraryInfo:info withNewLibraryInfo:updatedInfo forItem:item];
}

- (void)componentPublishingDetailsView:(DEComponentPublishingDetailsView *)detailsView
                        didSetPlatform:(NSString *)platform
                               forItem:(DEComponent *)item
{
  DEPatchEditorData *editorData = item.editorData;
  DEPatchEditorDataLibraryInfo *info = editorData.libraryInfo;

  DEPatchEditorDataLibraryInfo *updatedInfo = [[[DEPatchEditorDataLibraryInfoBuilder
    patchEditorDataLibraryInfoFromExistingPatchEditorDataLibraryInfo:info] withPlatform:platform] build];

  [self _replaceOldLibraryInfo:info withNewLibraryInfo:updatedInfo forItem:item];
}

- (void)_replaceOldLibraryInfo:(DEPatchEditorDataLibraryInfo *)info
            withNewLibraryInfo:(DEPatchEditorDataLibraryInfo *)updatedInfo
                       forItem:(DEComponent *)item
{
  if (info == updatedInfo || [info isEqualTo:updatedInfo]) {
    return; // Skip if no change to library info.
  }

  DEPatchEditorData *editorData = [item.editorData modelWithLibraryInfo:updatedInfo];
  DEComponent *newItem = [item modelByApplyingEditorData:editorData];
  DEInsertionModel *insertionModel = [DEInsertionModel modelWithPatch:newItem values:@{}];
  [_modelController.editor insertInsertionModel:insertionModel];

  // we need to refresh the model for the new data
  [_components removeObject:item];
  [_components addObject:newItem];
  if ([_selectedComponents containsObject:item]) {
    [_selectedComponents removeObject:item];
    [_selectedComponents addObject:newItem];
  }
  [_viewModel loadComponents:_components.copy];

  // we need to refresh the collectionview to reflect the updated model
  [_collectionView deselectAll:self];
  [_collectionView reloadData];
  NSIndexPath *indexPath = [_viewModel indexPathForItem:newItem];
  [_collectionView selectItemsAtIndexPaths:[NSSet setWithObject:indexPath]
                            scrollPosition:NSCollectionViewScrollPositionBottom];
  [self collectionView:_collectionView didSelectItemsAtIndexPaths:[NSSet setWithObject:indexPath]];
  _editedComponentInfo = YES;
}

#pragma mark - DEPatchInfoDescriptionParserDelegate

- (void)refreshSelected
{
  [self _generatePreviewForComponent:[_viewModel itemForIndexPath:_collectionView.selectionIndexPaths.anyObject]];
}

#pragma mark - DESystemPublishingStepViewController

- (NSString *)stepSubtitle
{
  return NSLocalizedString(@"Components", @"Components tab subtitle for System publishing wizard");
}

- (NSString *)stepSubtitleCompleted
{
  NSString *numberOfComponents;
  if (_selectedComponents.count == 0) {
    numberOfComponents = @"Select Components";
  } else {
    numberOfComponents = [NSString
      stringWithFormat:NSLocalizedString(@"Components: %lu", @"Selected components count"), _selectedComponents.count];
  }

  return numberOfComponents;
}

- (DEComponentPublishingSystemInfoModel *)formatContentAndMergeDetailsFromThisStepIntoSystemInfoModel:
  (DEComponentPublishingSystemInfoModel *)model
{
  // Mutate the model with the selected components, then return the new instance
  return [model withComponents:_selectedComponents.allObjects];
}

- (BOOL)hasValidContent
{
  return _selectedComponents.count > 0;
}

#pragma mark - Analytics

- (void)logAnalyticsOnContinue
{
  [self trackComponentSystemPublishingComponentSelection:DEComponentSystemPublishingInteractionResultPressedContinue
                                      componentsSelected:_selectedComponents.count
                                     componentsAvailable:_components.count
                                             isNewSystem:_isNewSystem
                                     editedComponentInfo:_editedComponentInfo];
}

#pragma mark - DEPatchViewDelegate

- (void)patchClickedDuringInsertion:(DEIdentifier)patch
{
}

- (void)rightClickSelectionForPatch:(DEIdentifier)patch
{
}

- (nullable NSMenu *)contextMenuForNativePatch:(DEIdentifier)patch
{
  return nil;
}

- (void)patchLayerPreviewSingleClicked:(DEIdentifier)patch
{
}

- (BOOL)hasTypeMenuForNativePath:(DEIdentifier)patch
{
  return NO;
}

- (void)contextMenuChangeNumberOfInputs:(NSUInteger)inputCount forPatch:(nonnull DEPatchInstance *)patch
{
}

- (void)contextMenuChangeNumberOfOutputs:(NSUInteger)inputCount forPatch:(nonnull DEPatchInstance *)patch
{
}

- (BOOL)canEditCurrentContainer
{
  return NO;
}

- (void)patchPortCountBeganChanging:(DEIdentifier)patch
{
}

- (void)patchPortCountEndedChanging:(DEIdentifier)patch
{
}

- (void)updatePatchEditingPortCountFieldInWindow:(CGPoint)locationInWindow
                                 shouldShowCount:(BOOL)shouldShowCount
                                            text:(nonnull NSAttributedString *)text
{
}

- (void)autoLayoutSelectedPatches:(nonnull NSArray<NSNumber *> *)patches
{
}

- (void)autoLayoutComment:(DEIdentifier)commentIdentifier
{
}

- (void)showExtendedValue:(nullable DEPortValueViewController *)portValueViewController
           componentIndex:(NSUInteger)componentIndex
                  editing:(BOOL)editing
                    force:(BOOL)force
{
}

- (BOOL)shouldDismissExtendedPortViewUsingMouseLocation:(CGPoint)mouseLocationInWindow
{
  return YES;
}

- (BOOL)isDisplayingExtendedViewForPortController:(nonnull DEPortValueViewController *)portValueViewController
                                   editingSubport:(NSUInteger)editingSubport
{
  return NO;
}

- (CGPoint)originInEditorPosition:(CGPoint)position
{
  return CGPointZero;
}

- (void)updatePatchLayout:(nonnull DEPatchViewLayout *)patchViewLayout
{
}

- (BOOL)isTopPatchForHoverEvents:(nonnull DEPatchView *)patchView atPoint:(NSPoint)point
{
  return NO;
}

- (nonnull DEPatchViewLayout *)patchLayoutByID:(DEIdentifier)patchID
{
  return _patchViewLayout;
}

- (void)doubleClicked:(NSGestureRecognizer *)gesture patch:(DEIdentifier)patch
{
}

- (void)draggedPatch:(NSGestureRecognizer *)gesture patch:(DEIdentifier)patch
{
}

- (NSMenu *)menuForPatch:(DEIdentifier)patch
{
  return nil;
}

- (void)mouseDownOnPatch:(NSGestureRecognizer *)gesture patch:(DEIdentifier)patch
{
}

- (void)mediaPreviewOfType:(DEResourceType)type wasDoubleClickedForPorts:(NSArray<NSNumber *> *)portIdentifiers
{
}

- (void)mediaPreviewRemovedMediaForPort:(DEPortModel *)port
{
}

- (void)mediaPreviewWasUpdatedWithData:(NSData *)data
                                  type:(NSString *)type
                              fileName:(NSString *)fileName
                               forPort:(DEIdentifier)port
{
}

- (void)mediaPreviewWasUpdatedWithURL:(NSURL *)URL forPort:(DEIdentifier)port
{
}

- (NSArray *)validFileExtensionsForMediaPreviewOfType:(DEResourceType)type
{
  return @[];
}

- (NSArray *)validPastedDataContentTypesForMediaPreview
{
  return @[];
}

- (void)patchTitleBeganEditing:(DEIdentifier)patch
{
}

- (void)patchTitleEndedEditing:(DEIdentifier)patch withText:(NSString *)text
{
}

- (void)globalWirelessReceiverRemoveConnection:(DEIdentifier)patchIdentifier
{
}

- (void)wirelessReceiver:(DEIdentifier)receiver shouldConnectToBroadcaster:(DEIdentifier)broadcaster
{
}

- (void)wirelessReceiver:(DEIdentifier)receiver shouldFocusBroadcaster:(DEIdentifier)broadcaster
{
}

- (void)wirelessReceiverShouldConnectToGlobalBroadcasterWithType:(DETypeInfo *)broadcasterTypeInfo
                                                         andName:(NSString *)broadcasterName
                                                        forPatch:(DEIdentifier)patchIdentifier
{
}

- (void)repositionPatchWithDelta:(CGPoint)delta forPatch:(DEPatchInstance *)patch
{
}

- (void)doubleClickedPortDot:(NSView *)portDot port:(DEIdentifier)port patch:(DEIdentifier)patch isInput:(BOOL)isInput
{
}

- (void)draggedPortDot:(NSGestureRecognizer *)gesture
              withView:(NSView *)portView
           gestureTime:(QPLTimestamp)gestureTime
                  port:(DEIdentifier)port
                 patch:(DEIdentifier)patch
                 point:(CGPoint)point
               isInput:(BOOL)isInput
{
}

- (void)mouseDownOnPortDot:(NSView *)portDot port:(DEIdentifier)port patch:(DEIdentifier)patch isInput:(BOOL)isInput
{
}

- (void)singleClickedPortDot:(NSView *)portDot port:(DEIdentifier)port patch:(DEIdentifier)patch isInput:(BOOL)isInput
{
}

- (nullable NSMenu *)menuForPortDot:(DEIdentifier)port patch:(DEIdentifier)patch isInput:(BOOL)isInput
{
  return nil;
}

- (BOOL)commitEditingAndReturnError:(NSError *__autoreleasing _Nullable *_Nullable)error
{
  return NO;
}

- (void)encodeWithCoder:(nonnull NSCoder *)coder
{
}

@end
