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

#import "DESplitViewController.h"

#import <cmath>

#import <DEReportObjC/DEReportObjC.h>
#import <Utils/DSetterDefines.h>

#pragma mark - DESplitView

@interface DESplitView : NSSplitView
@property (nonatomic, readwrite, copy) NSColor *dividerColorOverride;
@end

@implementation DESplitView
- (NSColor *)dividerColor
{
  return _dividerColorOverride ?: [super dividerColor];
}

@end

#pragma mark - Helper Functions

CGFloat DESplitViewDimension(const DESplitViewControllerDirection direction, const CGRect &bounds)
{
  switch (direction) {
    case DESplitViewControllerDirectionHorizontal:
      return bounds.size.height;
    case DESplitViewControllerDirectionVertical:
      return bounds.size.width;
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(DESplitViewControllerDirection, direction);
  }
}

NS_INLINE CGFloat DESplitViewMinDimension(DESplitViewControllerDirection direction, CGRect frame)
{
  switch (direction) {
    case DESplitViewControllerDirectionHorizontal:
      return CGRectGetMinY(frame);
    case DESplitViewControllerDirectionVertical:
      return CGRectGetMinX(frame);
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(DESplitViewControllerDirection, direction);
  }
}

NS_INLINE CGFloat DESplitViewMaxDimension(DESplitViewControllerDirection direction, CGRect frame)
{
  switch (direction) {
    case DESplitViewControllerDirectionHorizontal:
      return CGRectGetMaxY(frame);
    case DESplitViewControllerDirectionVertical:
      return CGRectGetMaxX(frame);
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(DESplitViewControllerDirection, direction);
  }
}

#pragma mark - DESplitViewController

@interface DESplitViewController () <NSSplitViewDelegate, DESplitViewItemObserver>
@property (nonatomic, strong) DESplitView *view;
@end

@implementation DESplitViewController {
  NSMutableDictionary<NSNumber *, NSHashTable *> *_observersByDividerIndex;
  NSMutableDictionary<NSNumber *, NSNumber *> *_lastDividerPositionByIndex;
  // We need this to be ordered
  NSArray<DESplitViewItem *> *_items;
  // Cache by identifier for faster lookup
  NSMutableDictionary<NSString *, DESplitViewItem *> *_itemsLookup;
  NSMapTable *_viewsToSplitViewItemsMap;

  NSArray *_viewsBeforeMaximizing;

  BOOL _hasSetupInitialSplitViewFrames;

  NSColor *_dividerColor;
}

@dynamic view;
@dynamic viewIfLoaded;

- (instancetype)initWithItems:(NSArray<DESplitViewItem *> *)items direction:(DESplitViewControllerDirection)direction
{
  self = [super initWithNibName:nil bundle:nil];
  if (!self) {
    return nil;
  }

  // Set up places to store info for observers
  _observersByDividerIndex = [NSMutableDictionary dictionary];
  _lastDividerPositionByIndex = [NSMutableDictionary dictionary];

  _items = items;
  _itemsLookup = [NSMutableDictionary new];
  for (DESplitViewItem *item in items) {
    _itemsLookup[item.identifier] = item;
  }

  // The NSSplitView delegate API uses views to determine things so keep a map from views to our items
  // These should all be retained in other places
  _viewsToSplitViewItemsMap = [NSMapTable weakToWeakObjectsMapTable];

  _direction = direction;

  return self;
}

- (void)setDirection:(DESplitViewControllerDirection)direction
{
  DSetterReturnIfSameValue(_direction, direction);

  NSArray<NSNumber *> *updatedDividerPositions = nil;

  // If we already have a split view, then update the direction.
  DESplitView *const splitView = self.view;
  if (splitView) {
    // Compute the updated divider positions based on their relative position in the split view before and after.
    const CGFloat previousMaxSize = DESplitViewDimension(_direction, splitView.frame);
    const CGFloat updatedMaxSize = DESplitViewDimension(direction, splitView.frame);
    auto *mutableUpdatedDividerPositions = [NSMutableArray<NSNumber *> new];
    for (NSUInteger dividerIndex = 0; dividerIndex < _items.count - 1; ++dividerIndex) {
      const CGFloat previousDividerPosition = [self positionOfDividerAtIndex:dividerIndex];
      const CGFloat updatedDividerPosition = (previousDividerPosition / previousMaxSize) * updatedMaxSize;
      [mutableUpdatedDividerPositions addObject:@(updatedDividerPosition)];
    }
    updatedDividerPositions = [mutableUpdatedDividerPositions copy];
  }

  _direction = direction;

  if (splitView) {
    // Update the split direction.
    splitView.vertical = direction == DESplitViewControllerDirectionVertical;

    // Update position of dividers, if any specified.
    for (NSUInteger dividerIndex = 0; dividerIndex < updatedDividerPositions.count; ++dividerIndex) {
      [self setPosition:updatedDividerPositions[dividerIndex].floatValue ofDividerAtIndex:dividerIndex];
    }

    // Make sure that subviews are adjusted for new direction.
    [splitView adjustSubviews];
  }
}

- (void)invalidate
{
  for (DESplitViewItem *item in _items) {
    [item invalidate];
  }
}

- (void)loadView
{
  // Must be called before self.viewLoaded = YES so need to call super after. See NSSplitViewController docs for more info
  DESplitView *const splitView = [DESplitView new];
  splitView.delegate = self;
  splitView.vertical = _direction == DESplitViewControllerDirectionVertical;
  splitView.dividerStyle = NSSplitViewDividerStyleThin;
  if (_dividerColorOverride) {
    splitView.dividerColorOverride = _dividerColorOverride;
  }
  self.view = splitView;
}

- (void)viewDidLoad
{
  [super viewDidLoad];

  // Setup our items
  for (DESplitViewItem *item in _items) {
    [item addObserver:self];

    NSViewController *controller = item.viewController;

    [_viewsToSplitViewItemsMap setObject:item forKey:controller.view];

    CGRect frame = controller.view.frame;
    switch (_direction) {
      case DESplitViewControllerDirectionHorizontal:
        frame.size.height = item.computedInitialSize;
        break;
      case DESplitViewControllerDirectionVertical:
        frame.size.width = item.computedInitialSize;
        break;
      default:
        DE_SWITCH_UNEXPECTED_VALUE_REPORT(DESplitViewControllerDirection, _direction);
        break;
    }
    controller.view.frame = frame;

    [self addChildViewController:controller];
    [self.view addArrangedSubview:controller.view];
  }
}

- (void)viewWillAppear
{
  [super viewWillAppear];
  [self _setupInitialSplitViewFrames];
}

- (void)setDividerColorOverride:(NSColor *)dividerColorOverride
{
  DSetterReturnIfEqualObjects(_dividerColorOverride, dividerColorOverride);
  _dividerColorOverride = dividerColorOverride;
  if (self.viewLoaded) {
    self.view.dividerColorOverride = _dividerColorOverride;
  }
}

- (void)_setupInitialSplitViewFrames
{
  // Avoid doing this again if the window is hidden and unhidden.
  if (_hasSetupInitialSplitViewFrames) {
    return;
  }
  _hasSetupInitialSplitViewFrames = YES;

  // Try to lay out or views left->right (or top->bottom depending on direction).
  // We attempt to respect the preferredInitialSize for items while expanding views that allow for it
  NSMutableArray *dividerPositions = [NSMutableArray array];
  NSUInteger dividerPosition = 0;
  for (DESplitViewItem *item in _items) {
    if (item == _items.lastObject || item.preferredInitialSize != kDESplitViewItemUnconstrained) {
      CGFloat sizeForItem = item.computedInitialSize;
      if (item == _items.lastObject) {
        // Measure the divider position from the right/bottom
        dividerPosition = static_cast<NSUInteger>(DESplitViewDimension(_direction, self.view.bounds) - sizeForItem);
      } else {
        // We have a view after so push a new divider position
        dividerPosition += static_cast<NSUInteger>(std::round(sizeForItem));
      }
      // Push position
      [dividerPositions addObject:@(dividerPosition)];
    }
  }

  for (NSUInteger i = 0; i < dividerPositions.count; i++) {
    CGFloat position = [dividerPositions[i] floatValue];
    [self.view setPosition:position ofDividerAtIndex:i];

    // Keep track of our initial divider position as well
    [self _setLastDividerPosition:position forDividerAtIndex:i];
    [self _notifyObserversOfDividerPositionAtIndex:i];
  }
}

- (CGFloat)positionOfDividerAtIndex:(NSUInteger)index
{
  return [self _dividerPositionAtIndex:index];
}

- (void)setPosition:(CGFloat)position ofDividerAtIndex:(NSUInteger)index
{
  [self.view setPosition:position ofDividerAtIndex:index];
  [self.view adjustSubviews];
}

- (nullable DESplitViewItem *)itemWithIdentifier:(NSString *)identifier
{
  return _itemsLookup[identifier];
}

#pragma mark - Maximizing

- (void)maximizeItemWithIdentifier:(NSString *)identifier
{
  DESplitViewItem *item = [self itemWithIdentifier:identifier];
  _viewsBeforeMaximizing = [self.view.arrangedSubviews copy];
  for (NSView *v in _viewsBeforeMaximizing) {
    if (v == item.viewController.view) {
      continue;
    }
    [v removeFromSuperview];
  }
  [self.view adjustSubviews];
  [self.view setNeedsLayout:YES];
}

- (void)restoreMaximizedItem
{
  if (!_viewsBeforeMaximizing) {
    return;
  }

  [self.view.arrangedSubviews makeObjectsPerformSelector:@selector(removeFromSuperview)];
  for (NSView *v in _viewsBeforeMaximizing) {
    [self.view addArrangedSubview:v];
  }
  [self.view adjustSubviews];
  [self.view setNeedsLayout:YES];
  _viewsBeforeMaximizing = nil;
}

- (BOOL)itemWithIdentifierMaximized:(NSString *)identifier
{
  return self.view.arrangedSubviews.count == 1 &&
    self.view.arrangedSubviews.firstObject == [self itemWithIdentifier:identifier].viewController.view;
}

#pragma mark - Observers

- (void)_setLastDividerPosition:(CGFloat)position forDividerAtIndex:(NSUInteger)index
{
  _lastDividerPositionByIndex[@(index)] = @(position);
}

- (CGFloat)_lastDividerPositionAtIndex:(NSUInteger)index
{
  return [_lastDividerPositionByIndex[@(index)] floatValue];
}

- (CGFloat)_dividerPositionAtIndex:(NSUInteger)index
{
  DESplitViewItem *item = _items[index];
  NSView *v = item.viewController.view;
  if (item.collapsed) {
    // Collapsed, so return MIN dimension.
    return DESplitViewMinDimension(_direction, v.frame);
  } else {
    // Expanded, so return MAX dimension.
    return DESplitViewMaxDimension(_direction, v.frame);
  }
}

- (void)_notifyObserversOfDividerPositionAtIndex:(NSUInteger)index
{
  CGFloat position = [self _dividerPositionAtIndex:index];
  NSArray *observers = _observersByDividerIndex[@(index)].allObjects;
  for (id<DESplitViewControllerDivideObserver> obs in observers) {
    [self _notifyObserver:obs ofSplitPosition:position atIndex:index];
  }
}

- (void)_notifyObserver:(id<DESplitViewControllerDivideObserver>)obs
        ofSplitPosition:(CGFloat)position
                atIndex:(NSUInteger)index
{
  [obs splitViewController:self dividerAtIndex:index updatedPosition:position];
}

- (void)addDivideObserver:(id<DESplitViewControllerDivideObserver>)observer forDividerAtIndex:(NSUInteger)index
{
  NSHashTable *observersForIndex = _observersByDividerIndex[@(index)];
  if (!observersForIndex) {
    observersForIndex = [NSHashTable weakObjectsHashTable];
    _observersByDividerIndex[@(index)] = observersForIndex;
  }

  // Get notified about when the view before the divider changes its frame
  DESplitViewItem *itemBefore = _items[index];
  NSView *v = itemBefore.viewController.view;
  v.postsFrameChangedNotifications = YES;

  auto __weak weakSelf = self;
  [[NSNotificationCenter defaultCenter] addObserverForName:NSViewFrameDidChangeNotification
                                                    object:v
                                                     queue:NSOperationQueue.mainQueue
                                                usingBlock:^(NSNotification *note) {
                                                  auto strongSelf = weakSelf;
                                                  if (!strongSelf) {
                                                    return;
                                                  }

                                                  NSView *observed = note.object;
                                                  DESplitViewItem *item =
                                                    [strongSelf->_viewsToSplitViewItemsMap objectForKey:observed];

                                                  // Don't update our last known divider position if we are now collapsed
                                                  if (item.collapsed) {
                                                    return;
                                                  }

                                                  // We capture index in this block
                                                  [strongSelf _notifyObserversOfDividerPositionAtIndex:index];
                                                }];

  [observersForIndex addObject:observer];

  // Notify this observer of our current divider position
  [self _notifyObserver:observer ofSplitPosition:[self _dividerPositionAtIndex:index] atIndex:index];
}

- (void)removeDivideObserver:(id<DESplitViewControllerDivideObserver>)observer
{
  // May be a little slow but our set of observers should always be super small
  [_observersByDividerIndex enumerateKeysAndObjectsUsingBlock:^(NSNumber *key, NSHashTable *observers, BOOL *stop) {
    [observers removeObject:observer];
  }];
}

#pragma mark - DESplitViewItemObserver

- (void)splitViewItem:(DESplitViewItem *)item collapsedChanged:(BOOL)collapsed
{
  // Find the index of the divider for this view
  NSUInteger itemIndex = [_items indexOfObject:item];
  DEReportMustFixIf(itemIndex == NSNotFound,
                    @"Failed to find item in our split view item collection. This is almost certainly a bug");

  // Find the divider to the left of the view (or the first divider for the first view)
  NSUInteger splitIndex = MAX(0, (NSInteger)itemIndex - 1);
  [self _notifyObserversOfDividerPositionAtIndex:splitIndex];

  // Re-layout our subviews and if we are uncollapsed then also update the item's views
  if (!collapsed) {
    [item.viewController.view setNeedsLayout:YES];
  }
  [self.view adjustSubviews];
  [self.view setNeedsLayout:YES];
}

#pragma mark - NSSplitViewDelegate

- (DESplitViewItem *)_itemForView:(NSView *)view
{
  return [_viewsToSplitViewItemsMap objectForKey:view];
}

- (BOOL)splitView:(NSSplitView *)splitView canCollapseSubview:(NSView *)subview
{
  return [self _itemForView:subview].canCollapse;
}

- (BOOL)splitView:(NSSplitView *)splitView shouldAdjustSizeOfSubview:(NSView *)view
{
  return ![self _itemForView:view].isFixedPanel;
}

- (CGFloat)splitView:(NSSplitView *)splitView
  constrainMinCoordinate:(CGFloat)proposedMinimumPosition
             ofSubviewAt:(NSInteger)dividerIndex
{
  // Min coordinate is constrained by either
  // - The min size of the view to the left of the divider
  // - The max size of the view to the right of the divider

  DESplitViewItem *beforeDivider = _items[dividerIndex];
  DESplitViewItem *afterDivider = _items[dividerIndex + 1];

  CGFloat frameDimension = DESplitViewDimension(_direction, self.view.bounds);
  if (beforeDivider.minimumSize != kDESplitViewItemUnconstrained &&
      proposedMinimumPosition < beforeDivider.minimumSize) {
    proposedMinimumPosition = beforeDivider.minimumSize;
  }
  if (afterDivider.maximumSize != kDESplitViewItemUnconstrained &&
      proposedMinimumPosition < frameDimension - afterDivider.maximumSize) {
    proposedMinimumPosition = frameDimension - afterDivider.maximumSize;
  }
  return proposedMinimumPosition;
}

- (CGFloat)splitView:(NSSplitView *)splitView
  constrainMaxCoordinate:(CGFloat)proposedMaximumPosition
             ofSubviewAt:(NSInteger)dividerIndex
{
  // Max coordinate is constrained by either
  // - The max size of the view to the left of the divider
  // - The min size of the view to the right of the divider

  // Find the items that are around this divider index
  DESplitViewItem *beforeDivider = _items[dividerIndex];
  DESplitViewItem *afterDivider = _items[dividerIndex + 1];

  CGFloat frameDimension = DESplitViewDimension(_direction, self.view.bounds);
  if (beforeDivider.maximumSize != kDESplitViewItemUnconstrained &&
      proposedMaximumPosition > beforeDivider.maximumSize) {
    proposedMaximumPosition = beforeDivider.maximumSize;
  }
  if (afterDivider.minimumSize != kDESplitViewItemUnconstrained &&
      proposedMaximumPosition > frameDimension - afterDivider.minimumSize) {
    proposedMaximumPosition = frameDimension - afterDivider.minimumSize;
  }

  return proposedMaximumPosition;
}

- (NSRect)splitView:(NSSplitView *)splitView
      effectiveRect:(NSRect)proposedEffectiveRect
       forDrawnRect:(NSRect)drawnRect
   ofDividerAtIndex:(NSInteger)dividerIndex
{
  if (!_extendCollapseSupportToAccountForWindowTitlebar) {
    return proposedEffectiveRect;
  }

  // Only support this for the first divider and only when our first view is collapsed
  DESplitViewItem *beforeDivider = _items[dividerIndex];
  if (_extendCollapseSupportToAccountForWindowTitlebar && dividerIndex == 0 && beforeDivider.isCollapsed) {
    return CGRectOffset(proposedEffectiveRect, 0, 55);
  }

  return proposedEffectiveRect;
}

@end
