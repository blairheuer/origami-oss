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

#import "DYTestView.h"

#import <Utils/DESafeAccess.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DYTestView {
  NSMutableArray<id<DYViewProtocol>> *_views;
  DYTestView *_superview;
}

- (void)addSubview:(id<DYViewProtocol>)view
{
  if (_views == nil) {
    _views = [NSMutableArray array];
  }
  [_views addObject:view];

  if (auto *const asTestView = DESafeCastToClass(view, DYTestView)) {
    asTestView->_superview = self;
  }
}

- (NSArray<id<DYViewProtocol>> *)subViews
{
  return [_views copy];
}

- (void)removeFromSuperview
{
  if (_superview) {
    [_superview->_views removeObject:self];
  }
}

@end

@implementation DYTestFixedSizeView {
  CGSize _size;
}

- (instancetype)initWithSize:(CGSize)size
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _size = size;
  return self;
}

- (CGSize)autoSize:(CGSize)availableSize
{
  return _size;
}

- (BOOL)hasFixedSize
{
  return YES;
}

@end

@implementation DYTestAutoSizingView {
  CGSize _size;
}

- (instancetype)initWithSize:(CGSize)size
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _size = size;
  return self;
}

- (void)changeIntrinsicSize:(CGSize)size
{
  _size = size;
}

- (CGSize)autoSize:(CGSize)availableSize
{
  return _size;
}

- (BOOL)hasFixedSize
{
  return NO;
}

@end

@implementation DYTestFixedHeight {
  CGFloat _height;
}

- (instancetype)initWithHeight:(CGFloat)height
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _height = height;
  return self;
}

- (CGSize)autoSize:(CGSize)availableSize
{
  return CGSizeMake(availableSize.width, _height);
}

- (BOOL)hasFixedSize
{
  return YES;
}

@end

NS_ASSUME_NONNULL_END
