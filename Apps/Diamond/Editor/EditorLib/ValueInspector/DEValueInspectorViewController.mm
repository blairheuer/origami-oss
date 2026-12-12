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

#import "DEValueInspectorViewController.h"

#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DEEditorFocus+Constructors.h>
#import <EditorLib/DEResourceManager.h>
#import <EditorLib/DEStyle.h>
#import <Model/DEComposition.h>
#import <Model/DEConnectionModel.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel.h>
#import <Model/DEResourceInfo.h>
#import <Model/DEValueFormatter.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <Utils/DESafeAccess.h>
#import <Utils/DSetterDefines.h>
#import <Utils/NSIndexPath+DAdditions.h>

#import "DEModelController.h"
#import "DEValueInspectorDesignConstants.h"
#import "DEValueInspectorPopoverController.h"
#import "DEValueInspectorRowItemView.h"
#import "DEValueInspectorView.h"

static NSString *const kValueInspectorRowIdentifier = @"kValueInspectorRowIdentifier";

@interface DEValueInspectorViewController () <NSCollectionViewDelegate,
                                              NSCollectionViewDataSource,
                                              NSCollectionViewDelegateFlowLayout,
                                              DEPortValueObserver> {
  DEValueInspectorView *_view;
  NSCollectionView *_collectionView;
  NSCollectionViewFlowLayout *_flowLayout;
  NSArray<DEValue *> *_values;

  NSTrackingArea *_trackingArea;
  NSIndexPath *_hoveredItemIndex;

  CGFloat _rowWidth;

  CGSize _cachedAspectRatioSize;
  BOOL _aspectRatioSizeCacheValid;
  CGSize _cachedRowItemSize;
  BOOL _rowItemSizeCacheValid;

  CGSize _lastAppliedContentSize;

  DEIdentifier _currentContainerID;
}
@end

@implementation DEValueInspectorViewController

- (instancetype)init
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _rowWidth = kMinWidth;

  return self;
}

- (void)dealloc
{
  _collectionView.delegate = nil;
  _collectionView.dataSource = nil;
  _collectionView = nil;
  _hoveredItemIndex = nil;
}

- (void)loadView
{
  _view = [[DEValueInspectorView alloc] initWithFrame:CGRectZero];
  _view.delegate = self;
  _view.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
  [_view setValueCount:_values.count];
  [_view setName:_name];
  self.view = _view;
}

- (void)viewDidLoad
{
  [super viewDidLoad];

  _flowLayout = [NSCollectionViewFlowLayout new];
  _flowLayout.minimumInteritemSpacing = 0.0;
  _flowLayout.minimumLineSpacing = 0.0;

  _collectionView = [NSCollectionView new];
  _collectionView.delegate = self;
  _collectionView.dataSource = self;
  _collectionView.backgroundView = [[NSView alloc] initWithFrame:CGRectZero];
  _collectionView.autoresizingMask = NSViewWidthSizable;
  _collectionView.collectionViewLayout = _flowLayout;
  _collectionView.selectable = NO;
  _collectionView.allowsMultipleSelection = NO;
  _collectionView.backgroundColors = @[ [NSColor deWashLightest] ];
  [_collectionView registerClass:[DEValueInspectorRowItem class] forItemWithIdentifier:kValueInspectorRowIdentifier];

  _view.scrollView.documentView = _collectionView;

  NSTrackingAreaOptions options = NSTrackingInVisibleRect | NSTrackingActiveAlways | NSTrackingMouseMoved;
  _trackingArea = [[NSTrackingArea alloc] initWithRect:CGRectZero options:options owner:self userInfo:nil];
  [self.view addTrackingArea:_trackingArea];
}

- (void)viewDidLayout
{
  [super viewDidLayout];

  if (_isDetaching) {
    return;
  }

  // Handle window resizing for detached popover
  if (!_popover && _view.window) {
    CGFloat newRowWidth = _view.window.contentView.frame.size.width;
    if (newRowWidth != _rowWidth) {
      _rowWidth = std::max(newRowWidth, kMinWidth);
      _rowItemSizeCacheValid = NO;
      [_collectionView.collectionViewLayout invalidateLayout];
    }
  }
}

- (void)viewDidAppear
{
  if (!_isLoopedValue) {
    [_modelController.portValuesManager addObserver:self forPort:_portModel.identifier];
  }
  [super viewDidAppear];
  [self updateContentSize];
  [_collectionView reloadData];

  // Adding control for each video player row item after detaching
  if (_typeInfo.type == DEValueType::VIDEO && !_isLoopedValue && !_popover) {
    NSInteger i = 0;
    while (i < _values.count) {
      DEValueInspectorRowItem *rowItem = DESafeCastToClass(
        [_collectionView itemAtIndexPath:[NSIndexPath indexPathForItem:i inSection:0]], DEValueInspectorRowItem);
      [rowItem enableVideoPreviewInteraction];
      i++;
    }
  }
}

- (void)viewDidDisappear
{
  if (!_isLoopedValue) {
    [_modelController.portValuesManager removeObserver:self forPort:_portModel.identifier];
  }
}

- (void)setSelectedLoopIndex:(NSUInteger)selectedLoopIndex
{
  DSetterReturnIfSameValue(_selectedLoopIndex, selectedLoopIndex);

  _selectedLoopIndex = selectedLoopIndex;
  if (!_isLoopedValue) {
    [_collectionView reloadData];
  }
}

- (void)setTypeInfo:(DETypeInfo *)typeInfo
{
  DSetterReturnIfEqualPointers_DOES_NOT_CHECK_OBJECT_EQUALITY_AND_SHOULD_RARELY_BE_USED(_typeInfo, typeInfo);

  _typeInfo = typeInfo;
  [self updateViewTypeInfo];
}

- (void)updateViewTypeInfo
{
  if (_view) {
    _aspectRatioSizeCacheValid = NO;
    _rowItemSizeCacheValid = NO;
    [_view setType:_typeInfo.type andSubtype:_typeInfo.subtype];
    [_collectionView reloadData];
  }
}

- (CGSize)getSize
{
  CGSize size = CGSize {kMinWidth, kMinHeight};

  // adjust width
  if (_typeInfo.type == DEValueType::VEC2 || _typeInfo.type == DEValueType::SPACING_VEC2 ||
      _typeInfo.type == DEValueType::DIMENSION_VEC2) {
    size.width = kVector2Width;
  } else if (_typeInfo.type == DEValueType::VEC3) {
    size.width = kVector3Width;
  } else if (_typeInfo.type == DEValueType::VEC4) {
    size.width = kVector4Width;
  } else if ((_typeInfo.type == DEValueType::IMAGE || _typeInfo.type == DEValueType::VIDEO) && !_isLoopedValue) {
    size.width = [self _calculateAspectRatioSizeForImage].width + (2 * kRowInsetPadding);
  } else if (_typeInfo.type == DEValueType::STRING && !_isLoopedValue) {
    size.width = [DEStyle mediaImagePortSize].width + 2 * kRowInsetPadding;

    if (_popover && _typeInfo.type == DEValueType::STRING && !_isLoopedValue) {
      DEValue *value = _values[0];
      NSString *text = [DEValueFormatter stringFromValue:value typeInfo:_typeInfo];
      CGFloat textHeight = [self heightForText:text withWidth:kMinWidth];
      // Use a smaller width for single line text.
      if (textHeight < kRowHeight) {
        size.width = kMinWidth;
      }
    }
  } else if (_typeInfo.type == DEValueType::BOOLEAN && !_view.headerContainer.enable) {
    size.width = _isLoopedValue ? kBooleanWidth : kBooleanWidthTight;
  }

  // adjust height
  CGFloat considerHeight = _isLoopedValue ? _values.count * kRowHeight : kRowHeight;
  if ((_typeInfo.type == DEValueType::IMAGE || _typeInfo.type == DEValueType::VIDEO) && !_isLoopedValue) {
    considerHeight = [self _calculateAspectRatioSizeForImage].height;
  }
  if (_typeInfo.type == DEValueType::STRING && !_isLoopedValue) {
    considerHeight = [DEStyle mediaImagePortSize].height;

    if (_popover) {
      // For STRING types in popover mode, shrink viewport if text is shorter than default
      DEValue *value = _values[0];
      NSString *text = [DEValueFormatter stringFromValue:value typeInfo:_typeInfo];

      if (text.length > 0) {
        CGFloat textWidth = size.width;
        CGFloat textHeight = [self heightForText:text withWidth:textWidth] + kRowInsetPadding;
        if (textHeight < [DEStyle mediaImagePortSize].height) {
          considerHeight = textHeight;
        }
      }
    }
  }

  considerHeight += 2 * kRowInsetPadding;
  if (_view.headerContainer.enable) {
    considerHeight += kHeaderHeight + kShowButtonHeightWithPadding + 1;
  }
  if (_view.progressIndicatorNode.enable) {
    considerHeight += _view.progressIndicator.intrinsicContentSize.height / 2;
  }
  if (considerHeight > kMaxHeight) {
    size.height = kMaxHeight;
  } else if (considerHeight > kMinHeight) {
    size.height = considerHeight;
  }

  return size;
}

- (void)portValuesManager:(DEPortValuesManager *)manager
       didChangePortValue:(DEValue *)value
        forPortIdentifier:(DEIdentifier)portId
{
  DSetterReturnIfEqualPointers_DOES_NOT_CHECK_OBJECT_EQUALITY_AND_SHOULD_RARELY_BE_USED(_value, value);
  DEPortModel *port = self.portModel;

  _value = value ?: port.defaultValue;
  [self setValue:_value];
}

- (void)setValue:(DEValue *)value
{
  NSArray *values = @[ value ];
  [self setValues:values];
}

- (void)setValues:(NSArray<DEValue *> *)values
{
  DSetterReturnIfEqualPointers_DOES_NOT_CHECK_OBJECT_EQUALITY_AND_SHOULD_RARELY_BE_USED(_values, values);

  const NSUInteger previousDisplayedRows = _isLoopedValue ? _values.count : 1;

  _values = [values copy];
  _aspectRatioSizeCacheValid = NO;
  _rowItemSizeCacheValid = NO;
  [_view setValueCount:_values.count];

  [self updateContentSize];

  // When the row structure is unchanged (same number of looped rows), update the
  // existing rows' values in place instead of reloading the whole collection view.
  // Looped values animate on every engine frame while the user interacts with the
  // viewer; a full reloadData on each frame recreates every row's value view and
  // makes NSCollectionView render the rows blank.
  const NSUInteger displayedRows = _isLoopedValue ? _values.count : 1;
  if (_isLoopedValue && displayedRows > 0 && displayedRows == previousDisplayedRows) {
    [self _updateVisibleLoopedRowValues];
  } else {
    [_collectionView reloadData];
  }
}

- (void)_updateVisibleLoopedRowValues
{
  for (NSCollectionViewItem *item in _collectionView.visibleItems) {
    NSIndexPath *indexPath = [_collectionView indexPathForItem:item];
    DEValueInspectorRowItem *rowItem = DESafeCastToClass(item, DEValueInspectorRowItem);
    if (rowItem && indexPath && indexPath.row >= 0 && (NSUInteger)indexPath.row < _values.count) {
      [rowItem updateValue:_values[indexPath.row]];
    }
  }
}

- (void)setCurrentContainer:(DEPatchContainer *)currentContainer
{
  _currentContainer = currentContainer;
  _currentContainerID = currentContainer.identifier;
}

#pragma mark - Public API

- (instancetype)copyForDetachedWindow
{
  DEValueInspectorViewController *newValueInspector = [DEValueInspectorViewController new];
  newValueInspector.delegate = self.delegate;
  newValueInspector.patchId = self.patchId;
  newValueInspector.dictionaryPortId = self.dictionaryPortId;
  newValueInspector.name = self.name;
  newValueInspector.portModel = self.portModel;
  newValueInspector.modelController = self.modelController;
  newValueInspector.resourceManager = self.resourceManager;
  newValueInspector.valueFormatter = self.valueFormatter;
  newValueInspector.currentContainer = self.currentContainer;
  newValueInspector.selectedLoopIndex = self.selectedLoopIndex;
  newValueInspector.isLoopedValue = self.isLoopedValue;
  [newValueInspector setValues:_values];
  newValueInspector->_rowWidth = _rowWidth;
  return newValueInspector;
}

- (void)updateForDetachedWindow
{
  _isDetaching = NO;
  [_view showTitleAndButton];
  [self updateViewTypeInfo];

  // Make this a child of the main window so that we will be contained in it.
  if (NSWindow *potentialParent = [[NSApplication sharedApplication] mainWindow]) {
    if (_view.window) {
      [potentialParent addChildWindow:_view.window ordered:NSWindowAbove];
    }
  }
}

- (CGFloat)heightForText:(NSString *)text withWidth:(CGFloat)width
{
  if (!text || text.length == 0 || width <= 0) {
    return 0;
  }

  NSDictionary *attributes = @{NSFontAttributeName : [NSFont fbeLoopValuesPopoverItemFont]};

  CGRect boundingRect =
    [text boundingRectWithSize:CGSizeMake(width, CGFLOAT_MAX)
                       options:NSStringDrawingUsesLineFragmentOrigin | NSStringDrawingUsesFontLeading
                    attributes:attributes
                       context:nil];
  return ceil(boundingRect.size.height);
}

- (void)updateContentSize
{
  if (_view) {
    // Store the top-left position before resizing
    CGPoint originalTopLeft =
      NSMakePoint(_view.window.frame.origin.x, _view.window.frame.origin.y + _view.window.frame.size.height);

    _view.isLoopedValue = _isLoopedValue;
    CGSize newSize = [self getSize];
    _rowWidth = newSize.width;
    if (_popover) {
      [_popover setContentSize:newSize];
    } else {
      [_view.window setContentSize:newSize];
    }
    _view.frame = {_view.frame.origin, newSize};

    // Restore the original top-left position after resizing
    if (_view.headerContainer.enable) {
      [_view.window setFrameTopLeftPoint:originalTopLeft];
    }
  }
}

- (void)closeDetachedWindow
{
  if (self.view.window == nil) {
    DEReportMustFix(@"Attempted to close detached window for value inspector but none exists.");
  } else if (!self.view.window.hasCloseBox) {
    DEReportMustFix(@"Attempted to close detached window for value inspector but in popover.");
  } else {
    [self.view.window close];
  }
}

- (void)setName:(NSString *)name
{
  _name = name;
  [_view setName:name];
}

- (void)setPortModel:(DEPortModel *)portModel
{
  _portModel = portModel;
  _typeInfo = portModel.typeInfo;
}

#pragma mark - NSCollectionViewDataSource

- (NSCollectionViewItem *)collectionView:(NSCollectionView *)collectionView
     itemForRepresentedObjectAtIndexPath:(NSIndexPath *)indexPath
{
  DEValueInspectorRowItem *rowItem = [[DEValueInspectorRowItem alloc] initWithValue:_values[indexPath.row]
                                                                          loopIndex:indexPath.row
                                                                          loopCount:_isLoopedValue ? _values.count : 1
                                                                           typeInfo:_typeInfo
                                                                 currentContainerID:_currentContainerID
                                                                    modelController:_modelController
                                                                    resourceManager:_resourceManager
                                                                     valueFormatter:_valueFormatter
                                                                          portModel:_portModel
                                                                    patchIdentifier:_patchId
                                                                      isLoopedValue:_isLoopedValue
                                                                            isInput:_isInput
                                                                        rowItemSize:[self _getRowItemSize]];

  if (indexPath.row == _selectedLoopIndex && _isLoopedValue) {
    _hoveredItemIndex = indexPath;
    [rowItem setHovered:YES];
  }

  return rowItem;
}

- (NSInteger)collectionView:(nonnull NSCollectionView *)collectionView numberOfItemsInSection:(NSInteger)section
{
  if (!_isLoopedValue) {
    return 1;
  }
  return _values.count;
}

- (NSSize)collectionView:(NSCollectionView *)collectionView
                  layout:(NSCollectionViewLayout *)collectionViewLayout
  sizeForItemAtIndexPath:(NSIndexPath *)indexPath
{
  return [self _getRowItemSize];
}

- (CGSize)_calculateAspectRatioSizeForImage
{
  if (_aspectRatioSizeCacheValid) {
    return _cachedAspectRatioSize;
  }

  DEIdentifier opaqueValue = _values.firstObject.opaqueValue ?: _portModel.defaultValue.opaqueValue;
  if (!opaqueValue) {
    _cachedAspectRatioSize = [DEStyle mediaImagePortSize];
    _aspectRatioSizeCacheValid = YES;
    return _cachedAspectRatioSize;
  }

  DEResourceInfo *info = [_resourceManager resourceInfoForOpaque:opaqueValue];
  CGSize resourceSize = info.size;

  // Resource may not be loaded yet
  if (resourceSize.width <= 0 || resourceSize.height <= 0) {
    return [DEStyle mediaImagePortSize];
  }

  CGFloat aspectRatio = MAX(resourceSize.width, resourceSize.height) / MIN(resourceSize.width, resourceSize.height);

  CGFloat maxDimension = [DEStyle mediaImagePortSize].width;

  // Determine if image is landscape or portrait
  CGSize result;
  if (resourceSize.width > resourceSize.height) {
    // Landscape: fix height to maxDimension, scale width by aspect ratio
    result = CGSizeMake(maxDimension * aspectRatio, maxDimension);
  } else {
    // Portrait or square: fix width to maxDimension, scale height by aspect ratio
    result = CGSizeMake(maxDimension, maxDimension * aspectRatio);
  }

  _cachedAspectRatioSize = result;
  _aspectRatioSizeCacheValid = YES;
  return result;
}

- (CGSize)_getRowItemSize
{
  if (_rowItemSizeCacheValid) {
    return _cachedRowItemSize;
  }

  CGSize result = CGSizeMake(std::max(_rowWidth - (2 * kRowInsetPadding), 0.), kRowHeight);

  if (_typeInfo.type == DEValueType::STRING && _values.count > 0 && !_isLoopedValue) {
    // For String types, size the content view to the text
    DEValue *value = _values[0];
    NSString *text = [DEValueFormatter stringFromValue:value typeInfo:_typeInfo];
    if (text.length > 0) {
      CGFloat width = _rowWidth - (2 * kRowInsetPadding);
      CGFloat height = [self heightForText:text withWidth:width] + kRowInsetPadding;
      if (width > 0 && height > 0) {
        result = CGSizeMake(width, height);
      } else {
        result = [DEStyle mediaImagePortSize];
      }
    }
  } else if ((_typeInfo.type == DEValueType::IMAGE || _typeInfo.type == DEValueType::VIDEO) && !_isLoopedValue) {
    if (!_popover && _view.window) {
      // for detached popover, use the resizable window
      CGSize windowSize = _view.window.contentView.frame.size;
      CGFloat width = windowSize.width - (2 * kRowInsetPadding);
      CGFloat headerUIHeight = kHeaderHeight + kShowButtonHeightWithPadding + (2 * kRowInsetPadding);
      CGFloat height = windowSize.height - headerUIHeight;

      if (width > 0 && height > 0) {
        result = CGSizeMake(width, height);
      } else {
        result = [self _calculateAspectRatioSizeForImage];
      }
    } else {
      result = [self _calculateAspectRatioSizeForImage];
    }
  }

  _cachedRowItemSize = result;
  _rowItemSizeCacheValid = YES;
  return result;
}

#pragma mark - Mouse movement

- (void)mouseMoved:(NSEvent *)event
{
  // This will update the highlighted item anytime the mouse moves
  // Note that key selection with up/down arrow is handled automatically by NSCollectionView
  NSPoint location = [event locationInWindow];
  location = [_collectionView convertPoint:location fromView:nil];
  if (!CGRectContainsPoint(_collectionView.bounds, location)) {
    return;
  }
  NSIndexPath *mouseOverItem = [_collectionView indexPathForItemAtPoint:location];
  if (!mouseOverItem || [mouseOverItem isEqual:_hoveredItemIndex]) {
    return;
  }

  // Hovering over a row will update "selected loop index" for the patch editor,
  // causing all patch views to show values for that loop index. This should only
  // happen if we are inspecting a loop.
  if (_isLoopedValue) {
    if (_hoveredItemIndex) {
      // Un-hover the old item
      DEValueInspectorRowItem *oldItem =
        DESafeCastToClass([_collectionView itemAtIndexPath:_hoveredItemIndex], DEValueInspectorRowItem);
      [oldItem setHovered:NO];
    }

    _hoveredItemIndex = mouseOverItem;

    [self.delegate valueInspector:self changeSelectedLoopIndex:_hoveredItemIndex.row];
    DEValueInspectorRowItem *newItem =
      DESafeCastToClass([_collectionView itemAtIndexPath:_hoveredItemIndex], DEValueInspectorRowItem);
    [newItem setHovered:YES];
  }
}

#pragma mark - DEValueInspectorViewDelegate

- (void)showPatch:(NSButton *)sender
{
  _currentContainer = [_modelController.composition findContainer:_currentContainerID];
  DEConnectionModel *connection = [_currentContainer findConnectionToInputPort:_dictionaryPortId];
  if (connection) {
    [self.delegate bouncePatchWithIdentifier:connection.fromPatch];
  } else {
    [self.delegate bouncePatchWithIdentifier:_patchId];
  }
}

@end
