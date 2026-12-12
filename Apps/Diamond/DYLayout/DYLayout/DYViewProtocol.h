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

#import <Foundation/Foundation.h>

#import <Common/DPlatformDefines.h>

/// Interface that describes a possible "View" object that is meant to be managed by a layout system
@protocol DYViewProtocol <NSObject>

@property (nonatomic, getter=isHidden) BOOL hidden;
@property (nonatomic) DERect frame;

- (void)addSubview:(id<DYViewProtocol>)view;
- (void)removeFromSuperview;

#pragma mark - KVO
- (void)addObserver:(NSObject *)observer
         forKeyPath:(NSString *)keyPath
            options:(NSKeyValueObservingOptions)options
            context:(void *)context;

- (void)removeObserver:(NSObject *)observer forKeyPath:(NSString *)keyPath context:(void *)context;
@end

/// For views that can be auto sizable they can report back their intrinsic size.
@protocol DYAutoSizableView <DYViewProtocol>

- (CGSize)autoSize:(CGSize)availableSize;

/// For views that are always the same size, they need to return true for this property.
- (BOOL)hasFixedSize;

/// This is overridden in DYViewProtocol which this extends, but if a view is auto sizable, its subviews
/// are not handled by this layout directly and thus do not need to conform to this protocol.
- (void)addSubview:(DRView *)view;

@end
