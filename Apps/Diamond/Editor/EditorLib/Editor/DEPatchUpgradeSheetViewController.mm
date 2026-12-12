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

#import "DEPatchUpgradeSheetViewController.h"

#import <Common/DRColor+MainColorSpace.h>
#import <DEDevice/DEDeviceInfo.h>
#import <DEReportObjC/DEReportObjC.h>
#import <DesktopUIUtils/NSImage+Color.h>
#import <EditorLib/DEComposition+NewDocumentCreator.h>
#import <EditorLib/DEDefaultPatchView.h>
#import <EditorLib/DEPatchLibrary.h>
#import <EditorLib/DEPatchView+Utils.h>
#import <EditorLib/DEPatchViewPreviewDelegate.h>
#import <EditorLib/DEStyleLibrary.h>
#import <EditorLib/NSImage+LayerIcons.h>
#import <EditorUtils/NSBundle+ImageLoading.h>
#import <Log/DLog.h>
#import <Model/DComponentReference+Utils.h>
#import <Model/DEColorKitModel.h>
#import <Model/DEColorStyleModel.h>
#import <Model/DECommonPatches.h>
#import <Model/DELayer.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DETextStyleModel.h>
#import <Model/DETypeKitModel.h>
#import <Model/DEValueFormatter.h>
#import <Renderer/DRPreview.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSArray+DAdditions.h>
#import <Utils/NSSet+DAdditions.h>

#import "DEPatchPickerCollectionViewFooter.h"
#import "DEPatchPickerCollectionViewHeader.h"
#import "DEPatchPickerViewModel.h"
#import "DEPatchUpgradeCollectionViewCategoryItem.h"
#import "DEPatchUpgradeCollectionViewSubitem.h"
#import "DEPatchUpgradeSheetViewModel.h"
#import "DEStyle.h"
#import "NSViewController+DEAnalytics.h"

typedef NS_ENUM(NSUInteger, DEPatchUpgradeComparisonTarget) {
  DEPatchUpgradeComparisonTargetCurrent,
  DEPatchUpgradeComparisonTargetUpdate,
};

static NSSet *ignoredPrototypeNames()
{
  static NSSet *ignoredPrototypeNames = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    ignoredPrototypeNames = [NSSet setWithArray:DEPatchPrototypeScreens()];
  });
  return ignoredPrototypeNames;
}

@implementation DEPatchUpgradeSheetViewController {
  __weak id<DEPatchUpgradeSheetViewControllerDelegate> _delegate;
  DEPatchUpgradeController *_upgradeController;
  __weak DEModelController *_modelController;

  DEPatchUpgradeSheetView *_view;
  DEPatchUpgradeSheetViewModel *_sheetViewModel;

  NSUInteger _upgradeableItemsCount;
  NSMutableDictionary<NSString *, DEStyledSystemInfo *> *_stylesToUpgrade;
  NSMutableArray<NSString *> *_prototypeNamesForUpgrade;

  DEUpgradeEntrypoint _entrypoint;

  NSIndexPath *_lastSelectedIndexPath;

  NSSet<DEUpgradeReferences *> *_upgradeReferences;
  NSDictionary<NSString *, NSString *> *_libraryPrototypeToCompositionPrototype;
}

- (instancetype)initWithDelegate:(id<DEPatchUpgradeSheetViewControllerDelegate>)delegate
               upgradeController:(DEPatchUpgradeController *)upgradeController
                 modelController:(DEModelController *)modelController
{
  self = [super initWithNibName:nil bundle:nil];
  if (!self) {
    return nil;
  }

  _delegate = delegate;
  _upgradeController = upgradeController;
  _modelController = modelController;

  return self;
}

- (void)present:(DECompositionUpgradeViewModel)compositionUpgradeViewModel entrypoint:(DEUpgradeEntrypoint)entrypoint
{
  _entrypoint = entrypoint;
  _view = [[DEPatchUpgradeSheetView alloc] initWithDelegate:self];
  self.view = _view;
  self.preferredContentSize = _view.bounds.size;

  // set up the collectionview
  [_view.upgradesView setDelegate:self];
  [_view.upgradesView setDataSource:self];

  // set up the view model
  _sheetViewModel = [DEPatchUpgradeSheetViewModel new];

  _upgradeReferences = compositionUpgradeViewModel.upgradeReferences;
  NSMutableDictionary<NSString *, NSString *> *libraryPrototypeToCompositionPrototype = [NSMutableDictionary new];

  NSMutableArray<DEPatchLibraryMain *> *prototypeInfos = [NSMutableArray new];
  for (DEUpgradeReferences *const upgradeReferences in _upgradeReferences) {
    auto *main = [_modelController.patchLibrary defaultMainForPrototype:upgradeReferences.toPrototype];
    if (main) {
      [prototypeInfos addObject:main];
    } else {
      DEReportMustFix(@"Unable to find main for upgrade.");
    }
    libraryPrototypeToCompositionPrototype[upgradeReferences.toPrototype] = upgradeReferences.fromPrototype;
  }
  _libraryPrototypeToCompositionPrototype = [libraryPrototypeToCompositionPrototype copy];

  [_sheetViewModel loadPrototypes:prototypeInfos andStyles:compositionUpgradeViewModel.stylesToUpgrade];

  _upgradeableItemsCount = prototypeInfos.count + compositionUpgradeViewModel.stylesToUpgrade.count;

  // Start with everything included for upgrade. Everything is keyed based on the prototype
  // of the component from the library, which is usually the same, but may be different.
  _prototypeNamesForUpgrade =
    [[_upgradeReferences.allObjects map:^_Nullable id(DEUpgradeReferences *const upgradeReference) {
      return upgradeReference.toPrototype;
    }] mutableCopy];
  _stylesToUpgrade = [compositionUpgradeViewModel.stylesToUpgrade mutableCopy];

  _lastSelectedIndexPath = nil;

  [self _syncUpdateButtonEnabledState];
}

- (void)viewDidAppear
{
  [super viewDidAppear];
  if ([_sheetViewModel numberOfSections] > 0 && [_sheetViewModel numberOfItemsInSection:0] > 0) {
    [self _selectFirstItem];
  }
}

#pragma mark - DEPatchUpgradeSheetViewDelegate

- (void)pressedCancel:(id)sender
{
  [self trackUpgradeFlowResult:_entrypoint
                        result:DEUpgradeSheetInteractionResultPressedCancel
             componentsUpdated:0
              updatesAvailable:_upgradeableItemsCount];
  [_delegate closeSheet];
}

- (void)pressedUpdate:(id)sender
{
  const NSUInteger updateCount = _prototypeNamesForUpgrade.count + _stylesToUpgrade.count;
  if (updateCount > 0) {
    [self trackUpgradeFlowResult:_entrypoint
                          result:DEUpgradeSheetInteractionResultPressedUpdate
               componentsUpdated:updateCount
                updatesAvailable:_upgradeableItemsCount];
    // Filter down all the possible upgradeReferences to just the ones still selected
    // by the prototype in the library.
    NSSet<DEUpgradeReferences *> *upgradeReferences =
      [_upgradeReferences filter:^BOOL(DEUpgradeReferences *upgradeReference) {
        return [_prototypeNamesForUpgrade containsObject:upgradeReference.toPrototype];
      }];
    // get all of the checked components and send back info to delegate
    [_delegate performUpgradesWithUpgradeReferences:upgradeReferences andStyles:[_stylesToUpgrade copy]];
    [_delegate closeSheet];
  }
}

#pragma mark - NSCollectionViewDelegate

- (NSSet<NSIndexPath *> *)collectionView:(NSCollectionView *)collectionView
           shouldSelectItemsAtIndexPaths:(NSSet<NSIndexPath *> *)indexPaths
{
  __block NSSet<NSIndexPath *> *returnIndexPaths;
  DEPatchUpgradeItem *item = [_sheetViewModel itemForIndexPath:indexPaths.anyObject];
  [item
    matchCategory:^(NSString *category) {
      returnIndexPaths = [NSSet setWithObject:_lastSelectedIndexPath];
    }
    patchLibraryMain:^(DEPatchLibraryMain *patchLibraryMain) {
      returnIndexPaths = indexPaths;
    }
    styledSystemInfo:^(DEStyledSystemInfo *styledSystemInfo, NSString *system) {
      returnIndexPaths = indexPaths;
    }
    colorStyleModel:^(DEColorStyleModel *colorStyleModel) {
      returnIndexPaths = indexPaths;
    }
    textStyleModel:^(DETextStyleModel *textStyleModel) {
      returnIndexPaths = indexPaths;
    }];

  return returnIndexPaths;
}

- (void)collectionView:(NSCollectionView *)collectionView didSelectItemsAtIndexPaths:(NSSet<NSIndexPath *> *)indexPaths
{
  if (_lastSelectedIndexPath == indexPaths.anyObject) {
    return;
  }

  _lastSelectedIndexPath = indexPaths.anyObject;
  [_view.comparisonView clearComparisonView];

  DEPatchUpgradeItem *item = [_sheetViewModel itemForIndexPath:indexPaths.anyObject];
  [item
    matchCategory:^(NSString *category) {
      return;
    }
    patchLibraryMain:^(DEPatchLibraryMain *patchLibraryMain) {
      if (![ignoredPrototypeNames() containsObject:patchLibraryMain.libraryInfo.prototype]) {
        if (patchLibraryMain.libraryInfo.type ==
            DEPatchTypeLayer) { // if the component is a layer, render the layer preview (if possible)
          [self _generatePreviewForPatch:patchLibraryMain.libraryInfo
            shouldUseCachedExternalComponent:YES
                                      target:DEPatchUpgradeComparisonTargetCurrent];
          [self _generatePreviewForPatch:patchLibraryMain.libraryInfo
            shouldUseCachedExternalComponent:NO
                                      target:DEPatchUpgradeComparisonTargetUpdate];
          [_view.comparisonView setBackgroundLayerForType:DEComparisonContentLayer];
        } else { // if the component is a patch, render the patch
          DEModelController *modelController = self->_modelController;
          DEValueFormatter *valueFormatter = [DEValueFormatter new];

          // Current/before preview
          DEExternalComponent *documentComponent =
            [_modelController.composition externalComponentWithPrototype:patchLibraryMain.libraryInfo.prototype];

          if (auto currentInstance = [documentComponent newInstanceWithIdentifier:DEIdentifierCreate()]) {
            DEPatchViewPreviewDelegate *patchViewDelegate =
              [[DEPatchViewPreviewDelegate alloc] initWithPatch:currentInstance];
            DEPatchView *currentPatchView = [DEPatchView getViewForPatch:currentInstance
                                                                delegate:patchViewDelegate
                                                         modelController:modelController
                                                          valueFormatter:valueFormatter
                                                         resourceManager:modelController.resourceManager];
            currentPatchView.contentsScale = [[NSScreen mainScreen] backingScaleFactor];
            NSImage *currentPatchImage = [currentPatchView imageRepresentation];
            [_view.comparisonView setCurrentPatch:currentPatchImage];
          }

          // Updated/after preview
          if (DEPatchInstance *updatedInstance =
                [patchLibraryMain.externalComponent newInstanceWithIdentifier:DEIdentifierCreate()]) {
            DEPatchViewPreviewDelegate *patchViewDelegate =
              [[DEPatchViewPreviewDelegate alloc] initWithPatch:updatedInstance];
            DEPatchView *updatedPatchView = [DEPatchView getViewForPatch:updatedInstance
                                                                delegate:patchViewDelegate
                                                         modelController:modelController
                                                          valueFormatter:valueFormatter
                                                         resourceManager:modelController.resourceManager];
            updatedPatchView.contentsScale = [[NSScreen mainScreen] backingScaleFactor];
            NSImage *updatePatchImage = [updatedPatchView imageRepresentation];
            [_view.comparisonView setUpdatePatch:updatePatchImage];
            [_view.comparisonView setBackgroundLayerForType:DEComparisonContentPatch];
          }
        }
      } else {
        [_view.comparisonView setBackgroundLayerForType:DEComparisonContentLayer];
      }
    }
    styledSystemInfo:^(DEStyledSystemInfo *styledSystemInfo, NSString *system) {
      // we don't show anything for the "Colors & Text Styles" item
      [_view.comparisonView setBackgroundLayerForType:DEComparisonContentStyle];
    }
    colorStyleModel:^(DEColorStyleModel *colorStyleModel) {
      // get the old matching style, if it exists
      if (DEStyledSystemInfo *info = [_modelController.styleLibrary
            systemWithIdentifier:[_sheetViewModel sectionForIndexPath:indexPaths.anyObject]]) {
        if (DEColorStyleModel *current = info.colorKitModel.colors[colorStyleModel.identifier]) {
          [_view.comparisonView setCurrentColor:[NSColor colorWithMainColorSpaceRed:current.redColor
                                                                              green:current.greenColor
                                                                               blue:current.blueColor
                                                                              alpha:current.alpha]];
        } else {
          [_view.comparisonView setCurrentColor:nil];
        }
      } else {
        [_view.comparisonView setCurrentColor:nil];
      }
      [_view.comparisonView setUpdateColor:[NSColor colorWithMainColorSpaceRed:colorStyleModel.redColor
                                                                         green:colorStyleModel.greenColor
                                                                          blue:colorStyleModel.blueColor
                                                                         alpha:colorStyleModel.alpha]];
      [_view.comparisonView setBackgroundLayerForType:DEComparisonContentStyle];
    }
    textStyleModel:^(DETextStyleModel *textStyleModel) {
      NSString *platform = _modelController.device.platform;
      // get the old matching style, if it exists
      if (DEStyledSystemInfo *info = [_modelController.styleLibrary
            systemWithIdentifier:[_sheetViewModel sectionForIndexPath:indexPaths.anyObject]]) {
        if (DETextStyleModel *current = info.typeKitModel.textStyles[textStyleModel.identifier]) {
          [_view.comparisonView setCurrentTextStyle:current.platformStyles[platform]];
        } else {
          [_view.comparisonView setCurrentTextStyle:nil];
        }
      } else {
        [_view.comparisonView setCurrentTextStyle:nil];
      }
      [_view.comparisonView setUpdateTextStyle:textStyleModel.platformStyles[platform]];
      [_view.comparisonView setBackgroundLayerForType:DEComparisonContentStyle];
    }];
}

- (void)_generatePreviewForPatch:(DEPatchLibraryInfo *)patchLibraryInfo
  shouldUseCachedExternalComponent:(BOOL)shouldUseCachedExternalComponent
                            target:(DEPatchUpgradeComparisonTarget)target
{
  // create a composition with just the patch
  DEComponentNewDocumentCreator newDocument = [DEComposition newEmptyDocument];
  DEComposition *composition = newDocument.composition;
  DEPatchLibraryMain *libraryMain = [_modelController.patchLibrary defaultMainForPrototype:patchLibraryInfo.prototype];
  DIdentifierMutableDictionary<DEValue *> *propValues = [DIdentifierMutableDictionary mutableCopyOf:newDocument.values];
  DELibraryInstance instance;
  NSArray<DEResourceInfo *> *resources;
  if (libraryMain) {
    instance = [libraryMain newUniqueInstance];
    // if the component is an external component, use the proper cached component for current or update
    DEExternalComponent *externalComponent = libraryMain.externalComponent;
    if (shouldUseCachedExternalComponent) {
      NSString *const prototype = _libraryPrototypeToCompositionPrototype[patchLibraryInfo.prototype];
      externalComponent = [_modelController.composition externalComponentWithPrototype:prototype];
      // We have to manually update the prototype on the instance, if it is different,
      // since we can only get the instance from the library version.
      if (![prototype isEqual:patchLibraryInfo.prototype]) {
        instance.instance = [instance.instance modelByChangingPrototype:prototype];
      }
    }
    if (externalComponent) {
      composition =
        [composition compositionWithLegacyExternalComponents:@{externalComponent.prototype : externalComponent}];
      resources = [externalComponent resourcesIncludingDependencies];
    }
  } else {
    DEComponentAndValues *_Nullable documentComponent =
      [_modelController documentComponentAndValuesForPrototype:patchLibraryInfo.prototype];
    if (documentComponent) {
      DEPatchLibraryMain *main = [[DEPatchLibraryMain alloc] initWithDocumentComponent:documentComponent];
      instance = [main newUniqueInstance];

      // if we are previewing an instance of a document component of opened composition
      // we add all the document components and their static values to the fake composition
      // in case the document we are previewing uses other document components.
      composition =
        [composition compositionWithLegacyDocumentComponents:_modelController.composition.legacyDocumentComponents];
      [propValues addEntriesFrom:_modelController.portValuesManager.staticPortValues];

      // we also add all the legacyExternalComponents for the same reason.
      composition =
        [composition compositionWithLegacyExternalComponents:_modelController.composition.legacyExternalComponents];
      resources = [documentComponent.resources allValues];
    }
  }

  DERoot *root = composition.root;
  root = [root modelByAddingPatch:instance.instance];
  DELayer *layer = [[DELayer alloc] initWithIdentifier:instance.instance.identifier sublayers:@[] maskedLayers:@[]];
  root = [root modelByUpdatingLayerHierarchy:[[DELayerHierarchy alloc] initWithTopLayers:@[ layer ]]];
  composition = [composition compositionWithRoot:root];

  auto __weak weakSelf = self;
  [DRPreview previewRootOfComposition:composition
                               values:instance.values
                            resources:resources
                               device:_modelController.device
                           completion:^(DRImage *image) {
                             if (auto strongSelf = weakSelf) {
                               if (image) {
                                 if (target == DEPatchUpgradeComparisonTargetCurrent) {
                                   [strongSelf->_view.comparisonView setCurrentImage:image];
                                 } else {
                                   [strongSelf->_view.comparisonView setUpdateImage:image];
                                 }
                               }
                             }
                           }];
}

- (void)_selectFirstItem
{
  [_sheetViewModel selectFirstItem];
  NSIndexPath *firstIndexPath = [NSIndexPath indexPathForItem:1 inSection:0];
  [_view.upgradesView.collectionView selectItemsAtIndexPaths:[NSSet setWithObject:firstIndexPath]
                                              scrollPosition:NSCollectionViewScrollPositionBottom];
  [self collectionView:_view.upgradesView.collectionView
    didSelectItemsAtIndexPaths:[NSSet setWithObject:firstIndexPath]];
}

#pragma mark - NSCollectionViewDelegateFlowLayout

- (CGSize)collectionView:(NSCollectionView *)collectionView
                  layout:(NSCollectionViewLayout *)collectionViewLayout
  sizeForItemAtIndexPath:(NSIndexPath *)indexPath
{
  CGFloat height = kDEPatchUpgradeCollectionViewItemHeight;
  if ([self _isIndexPathLastInSection:indexPath]) {
    height += kDEPatchPickerCollectionViewFooterHeight;
  }
  return CGSizeMake(kDEPatchUpgradeCollectionViewItemWidth, height);
}

#pragma mark - NSCollectionViewDataSource

- (NSInteger)numberOfSectionsInCollectionView:(nonnull NSCollectionView *)collectionView
{
  return [_sheetViewModel numberOfSections];
}

- (NSInteger)collectionView:(nonnull NSCollectionView *)collectionView numberOfItemsInSection:(NSInteger)section
{
  return [_sheetViewModel numberOfItemsInSection:section];
}

- (nonnull NSCollectionViewItem *)collectionView:(nonnull NSCollectionView *)collectionView
             itemForRepresentedObjectAtIndexPath:(nonnull NSIndexPath *)indexPath
{
  __block NSCollectionViewItem *retCell = nil;
  DEPatchUpgradeItem *item = [_sheetViewModel itemForIndexPath:indexPath];
  BOOL selected = [item isEqualTo:_sheetViewModel.selectedItem];
  [item
    matchCategory:^(NSString *category) {
      DEPatchUpgradeCollectionViewCategoryItem *cell =
        DESafeCastToClass([collectionView makeItemWithIdentifier:DEPatchUpgradeCollectionViewCategoryItemIdentifier
                                                    forIndexPath:indexPath],
                          DEPatchUpgradeCollectionViewCategoryItem);
      [cell setText:category];
      retCell = cell;
    }
    patchLibraryMain:^(DEPatchLibraryMain *patchLibraryMain) {
      DEPatchUpgradeCollectionViewItem *cell =
        DESafeCastToClass([collectionView makeItemWithIdentifier:DEPatchUpgradeCollectionViewItemIdentifier
                                                    forIndexPath:indexPath],
                          DEPatchUpgradeCollectionViewItem);
      cell.delegate = self;
      cell.item = item;
      cell.titleText = patchLibraryMain.libraryInfo.name;
      if (patchLibraryMain.libraryInfo.type == DEPatchTypeLayer) {
        [cell setIconImage:[self _iconImageForItem:patchLibraryMain.libraryInfo context:DEPreviewContextInsertLayer]
                      size:[DEStyle previewSizeForContext:DEPreviewContextInsertLayer]];
        [cell setIconImageSelected:[self _iconImageForItem:patchLibraryMain.libraryInfo
                                                   context:DEPreviewContextInsertLayerSelected]
                              size:[DEStyle previewSizeForContext:DEPreviewContextInsertLayerSelected]];
        [cell setIconImageLocal:[self _iconImageForItem:patchLibraryMain.libraryInfo
                                                context:DEPreviewContextInsertLocalComponent]
                           size:[DEStyle previewSizeForContext:DEPreviewContextInsertLocalComponent]];
        cell.isLocalComponent = DEPatchPrototypeLocalComponent(patchLibraryMain.libraryInfo.prototype);
      } else {
        NSImage *iconImage = [self.class bundleImageNamed:@"icon_patch"];
        NSImage *iconImageSelected = [self.class bundleImageNamed:@"icon_patch_selected"];
        [cell setIconImage:iconImage size:iconImage.size];
        [cell setIconImageSelected:iconImageSelected size:iconImageSelected.size];
      }
      [cell setSelected:selected];
      [cell setCheckboxChecked:[_prototypeNamesForUpgrade containsObject:patchLibraryMain.libraryInfo.prototype]];
      retCell = cell;
    }
    styledSystemInfo:^(DEStyledSystemInfo *styledSystemInfo, NSString *system) {
      DEPatchUpgradeCollectionViewItem *cell =
        DESafeCastToClass([collectionView makeItemWithIdentifier:DEPatchUpgradeCollectionViewItemIdentifier
                                                    forIndexPath:indexPath],
                          DEPatchUpgradeCollectionViewItem);
      cell.delegate = self;
      cell.item = item;
      cell.titleText = NSLocalizedString(@"Colors & Text Styles", @"Title for style item");
      NSImage *iconImage = [self.class bundleImageNamed:@"icon_styles"];
      NSImage *iconImageSelected = [self.class bundleImageNamed:@"icon_styles_selected"];
      [cell setIconImage:iconImage size:[DEStyle previewSizeForContext:DEPreviewContextInsertLayer]];
      [cell setIconImageSelected:iconImageSelected
                            size:[DEStyle previewSizeForContext:DEPreviewContextInsertLayerSelected]];
      cell.isLocalComponent = NO;
      [cell setSelected:selected];
      [cell setCheckboxChecked:_stylesToUpgrade[system] != nil];
      retCell = cell;
    }
    colorStyleModel:^(DEColorStyleModel *colorStyleModel) {
      DEPatchUpgradeCollectionViewSubitem *cell =
        DESafeCastToClass([collectionView makeItemWithIdentifier:DEPatchUpgradeCollectionViewSubitemIdentifier
                                                    forIndexPath:indexPath],
                          DEPatchUpgradeCollectionViewSubitem);
      cell.titleText = colorStyleModel.title;
      NSImage *iconImage = [self.class bundleImageNamed:@"icon_color"];
      [cell setIconImage:iconImage size:[DEStyle previewSizeForContext:DEPreviewContextInsertLayer]];
      [cell setSelected:selected];
      retCell = cell;
    }
    textStyleModel:^(DETextStyleModel *textStyleModel) {
      DEPatchUpgradeCollectionViewSubitem *cell =
        DESafeCastToClass([collectionView makeItemWithIdentifier:DEPatchUpgradeCollectionViewSubitemIdentifier
                                                    forIndexPath:indexPath],
                          DEPatchUpgradeCollectionViewSubitem);
      cell.titleText = textStyleModel.title;
      NSImage *iconImage = [self.class bundleImageNamed:@"icon_text"];
      [cell setIconImage:iconImage size:[DEStyle previewSizeForContext:DEPreviewContextInsertLayer]];
      [cell setSelected:selected];
      retCell = cell;
    }];
  return retCell;
}

- (NSView *)collectionView:(NSCollectionView *)collectionView
  viewForSupplementaryElementOfKind:(NSCollectionViewSupplementaryElementKind)kind
                        atIndexPath:(NSIndexPath *)indexPath
{
  if ([kind isEqual:NSCollectionElementKindSectionHeader]) {
    DEPatchPickerCollectionViewHeader *header =
      DESafeCastToClass([collectionView makeSupplementaryViewOfKind:NSCollectionElementKindSectionHeader
                                                     withIdentifier:DEPatchPickerCollectionViewHeaderIdentifier
                                                       forIndexPath:indexPath],
                        DEPatchPickerCollectionViewHeader);
    header.backgroundColor = [NSColor deWashLight];
    header.sectionText = [_sheetViewModel sectionForIndexPath:indexPath];
    return header;
  } else if ([kind isEqual:DEPatchPickerCollectionElementKindFooter]) {
    return DESafeCastToClass([collectionView makeSupplementaryViewOfKind:DEPatchPickerCollectionElementKindFooter
                                                          withIdentifier:DEPatchPickerCollectionViewFooterIdentifier
                                                            forIndexPath:indexPath],
                             DEPatchPickerCollectionViewFooter);
  }
  return nil;
}

- (NSImage *)_iconImageForItem:(DEPatchLibraryInfo *)patchLibraryInfo context:(DEPreviewContext)context
{
  return [NSImage de_imageForPrototype:patchLibraryInfo.prototype
                              platform:patchLibraryInfo.platform
                                system:patchLibraryInfo.system
                                  type:patchLibraryInfo.type
                          systemLookup:_modelController.patchLibrary.systemLookup
                             inContext:context
                                 scale:[[NSScreen mainScreen] backingScaleFactor]];
}

- (BOOL)_isIndexPathLastInSection:(NSIndexPath *)indexPath
{
  return [_view.upgradesView.collectionView numberOfItemsInSection:indexPath.section] == indexPath.item + 1;
}

- (void)_syncUpdateButtonEnabledState
{
  [_view setUpdateButtonEnabled:_prototypeNamesForUpgrade.count > 0 || _stylesToUpgrade.count > 0];
}

#pragma mark - DEPatchUpgradeCollectionViewItemDelegate

- (void)checkboxChanged:(BOOL)selected forItem:(DEPatchUpgradeItem *)item
{
  [item
    matchCategory:^(NSString *category) {
      return;
    }
    patchLibraryMain:^(DEPatchLibraryMain *patchLibraryMain) {
      if (selected) {
        [_prototypeNamesForUpgrade addObject:patchLibraryMain.libraryInfo.prototype];
      } else {
        [_prototypeNamesForUpgrade removeObject:patchLibraryMain.libraryInfo.prototype];
      }
    }
    styledSystemInfo:^(DEStyledSystemInfo *styledSystemInfo, NSString *system) {
      if (selected) {
        [_stylesToUpgrade setObject:styledSystemInfo forKey:system];
      } else {
        [_stylesToUpgrade removeObjectForKey:system];
      }
    }
    colorStyleModel:^(DEColorStyleModel *colorStyleModel) {
      // no-op
    }
    textStyleModel:^(DETextStyleModel *textStyleModel) {
      // no-op
    }];
  [self _syncUpdateButtonEnabledState];
}

@end
