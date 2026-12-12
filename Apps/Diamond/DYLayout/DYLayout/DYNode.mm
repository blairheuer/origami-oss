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

#import "DYNode.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Utils/CGGeometry+DAdditions.h>
#import <Utils/DESafeAccess.h>
#import <Utils/DSetterDefines.h>

#import "DYEdgeInsets.h"
#import "DYPosition.h"
#import "DYSize.h"

NS_ASSUME_NONNULL_BEGIN

// KVO Properties that we want to observe to warn developers of a possible missuse of the API.
static void *kDYKVOContext = &kDYKVOContext;
static NSString *const kDYHiddenKVOProperty = @"hidden";
static NSString *const kDYFrameKVOProperty = @"frame";

@implementation DYNode {
  BOOL _validSetter;
  id<DYViewProtocol> _view;
  BOOL _deferSyncingNodeEnableToViewHidden;
  BOOL _isScrollableContainer;
}

- (instancetype)initWithView:(id<DYViewProtocol>)view
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _view = view;
  _enable = YES;
  _validSetter = NO;
  _computedFrame = CGRectZero;
  _deferSyncingNodeEnableToViewHidden = NO;

  // For an auto sizing view the default size should be Auto otherwise zero.
  if ([view conformsToProtocol:@protocol(DYAutoSizableView)]) {
    _size = [DYSize W:DYDimension.Auto H:DYDimension.Auto];
  } else {
    _size = DYSize.Zero;
  }

  _origin = DYPosition.Relative;
  _margins = DYEdgeInsets.Zero;

  [self _registerKVOForDeveloperWarning];

  return self;
}

+ (instancetype)newWithView:(id<DYViewProtocol>)view
{
  DYNode *layer = [[DYNode alloc] initWithView:view];
  return layer;
}

- (void)_registerKVOForDeveloperWarning
{
#if DEBUG
  [_view addObserver:self
          forKeyPath:kDYHiddenKVOProperty
             options:NSKeyValueObservingOptionNew | NSKeyValueObservingOptionOld
             context:kDYKVOContext];

  [_view addObserver:self
          forKeyPath:kDYFrameKVOProperty
             options:NSKeyValueObservingOptionNew | NSKeyValueObservingOptionOld
             context:kDYKVOContext];
#endif
}

- (void)_unregisterKVOForDeveloperWarning
{
#if DEBUG
  [_view removeObserver:self forKeyPath:kDYHiddenKVOProperty context:kDYKVOContext];

  [_view removeObserver:self forKeyPath:kDYFrameKVOProperty context:kDYKVOContext];
#endif
}

- (void)dealloc
{
  [self _unregisterKVOForDeveloperWarning];
}

- (void)observeValueForKeyPath:(nullable NSString *)keyPath
                      ofObject:(nullable id)object
                        change:(nullable NSDictionary<NSKeyValueChangeKey, id> *)change
                       context:(void *_Nullable)context
{
  if (context == kDYKVOContext && [keyPath isEqualToString:kDYHiddenKVOProperty]) {
    DEReportMustFixIfNot(
      _validSetter,
      @"Don't update this property yourself. This view is managed by a layout system. Call enable/disable on this class instead.");
  } else if (context == kDYKVOContext && [keyPath isEqualToString:kDYFrameKVOProperty]) {
    if (_validSetter == NO) {
      BOOL apiMisuse = NO;
      BOOL validPosition = YES;
#if TARGET_OS_IPHONE
      CGRect r1 = [change[NSKeyValueChangeOldKey] CGRectValue];
      CGRect r2 = [change[NSKeyValueChangeNewKey] CGRectValue];
      if (self.parent != nil) { // means it's not root
        validPosition = CGPointEqualToPoint(r1.origin, r2.origin);
      }
      apiMisuse = !CGSizeEqualToSize(r1.size, r2.size) && !validPosition;
#else
      NSRect r1 = [change[NSKeyValueChangeOldKey] rectValue];
      NSRect r2 = [change[NSKeyValueChangeNewKey] rectValue];
      // Collection views get their frame changed automatically by the scrollview containing it, so we need to remove it.
      // Also, ignoring NSView manipulation as frameworks like NSPageController changes the frame, and cannot override this
      // behavior
      if (self.parent != nil) { // means it's not root
        validPosition = NSEqualPoints(r1.origin, r2.origin);
      }
      apiMisuse = ![object isKindOfClass:[NSCollectionView class]] && ![object isMemberOfClass:[NSView class]] &&
        !NSEqualSizes(r1.size, r2.size) && !validPosition;
#endif
      DEReportMustFixIf(
        apiMisuse,
        @"Don't update the frame property. This view is managed by a layout system. Update the size or origin property on this class instead.");
    }
  } else {
    [super observeValueForKeyPath:keyPath ofObject:object change:change context:context];
  }
}

- (void)setEnable:(BOOL)enable
{
  DSetterReturnIfSameValue(_enable, enable);
  _enable = enable;

  // Syncing enable to hidden is usually deferred so that a view will not be shown before it
  // has been properly laid out. However, before any layout has been done to this node, we do
  // not want to defer so that we can avoid showing the view for one frame until layout occurs.
  if (!_deferSyncingNodeEnableToViewHidden) {
    _validSetter = YES;
    _view.hidden = !_enable;
    _validSetter = NO;
  }

  [self setNeedsLayout];
}

- (void)setNeedsLayout
{
  [_parent setNeedsLayout];
}

- (BOOL)supportsAutoSizing
{
  id<DYAutoSizableView> obj = DESafeCastToProtocol(_view, DYAutoSizableView);
  if (obj) {
    return (obj.hasFixedSize || (_size.width.isAuto || _size.height.isAuto));
  }

  return NO;
}

- (BOOL)hasFixedSize
{
  id<DYAutoSizableView> obj = DESafeCastToProtocol(_view, DYAutoSizableView);
  if (obj) {
    return obj.hasFixedSize;
  }
  return NO;
}

#pragma mark - Protected Methods

- (void)setViewFrame:(CGRect)frame
{
  if (CGRectEqualToRect(_computedFrame, frame)) {
    return;
  }

  _computedFrame = frame;

  _validSetter = YES;
  _view.frame = CGRectKillNaNs(frame);
  _validSetter = NO;
}

- (id<DYViewProtocol>)managedView
{
  return _view;
}

- (CGSize)autoSize:(CGSize)availableSize
{
  id<DYAutoSizableView> obj = DESafeCastToProtocol(_view, DYAutoSizableView);
  if (obj) {
    return [obj autoSize:availableSize];
  }

  return CGSizeZero;
}

- (void)syncNodeEnableToViewHidden
{
  _validSetter = YES;
  _view.hidden = !_enable;
  _validSetter = NO;

  // This method is called when layout occurs, so mark that we now should defer syncing
  // enable to hidden so that it is done in sync with future layout passes.
  _deferSyncingNodeEnableToViewHidden = YES;
}

- (void)setIsScrollableContainer:(BOOL)isScrollableContainer
{
  DSetterReturnIfSameValue(_isScrollableContainer, isScrollableContainer);
  _isScrollableContainer = isScrollableContainer;
  [self setNeedsLayout];
}

- (BOOL)isScrollableContainer
{
  return _isScrollableContainer;
}

#pragma mark - Setters

- (void)setOrigin:(DYPosition *)origin
{
  DSetterReturnIfEqualObjects(_origin, origin);
  _origin = origin;
  [self setNeedsLayout];
}

- (void)setSize:(DYSize *)size
{
  DSetterReturnIfEqualObjects(_size, size);

#if DEBUG
  id<DYAutoSizableView> obj = DESafeCastToProtocol(_view, DYAutoSizableView);
  if (obj.hasFixedSize && (!(size.width.isAuto || size.height.isAuto))) {
    DEReportWarning(
      @"Trying to set a size that doesn't contain 'auto' for an auto-sizing view is going to be ignored.");
  }
#endif

  _size = size;
  [self setNeedsLayout];
}

- (void)setMargins:(DYEdgeInsets *)margins
{
  DSetterReturnIfEqualObjects(_margins, margins);
  _margins = margins;
  [self setNeedsLayout];
}

@end

NS_ASSUME_NONNULL_END
