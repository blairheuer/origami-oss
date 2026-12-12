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

#import <DYLayout/DYContainer.h>

NS_ASSUME_NONNULL_BEGIN

@class DYLoopIndexFieldNode;

@protocol DYLoopIndexFieldNodeDelegate <NSObject>
/// Called whenever the loop index has been changed.
- (void)loopIndexFieldNode:(DYLoopIndexFieldNode *)loopIndexField didChangeLoopIndex:(NSUInteger)loopIndex;
@end

/**
 Use this to display a consistent green text field to set loop indices.
 */
@interface DYLoopIndexFieldNode : DYContainer

- (instancetype)initWithView:(id<DYViewProtocol>)view D_NOT_DESIGNATED_INITIALIZER;
+ (instancetype)newWithView:(id<DYViewProtocol>)view D_NOT_DESIGNATED_INITIALIZER;

- (instancetype)init NS_DESIGNATED_INITIALIZER;
+ (instancetype)new;

/// Sets the loop index to display and loop count to use for control.
- (void)setLoopIndex:(NSUInteger)loopIndex loopCount:(NSUInteger)loopCount;

/// The delegate to get called back with changes.
@property (nonatomic, readwrite, weak) id<DYLoopIndexFieldNodeDelegate> delegate;

@end

NS_ASSUME_NONNULL_END
