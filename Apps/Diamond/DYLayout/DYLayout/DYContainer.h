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

#import <Common/DPlatformDefines.h>
#import <DYLayout/DYEnums.h>
#import <DYLayout/DYNode.h>
#import <Utils/DDefines.h>

@class DYEdgeInsets;
@class DYSpacing;

NS_ASSUME_NONNULL_BEGIN

/// This class represents a container node in a layout.
/// It has the same properties as Origami for handling layout. It needs a managed view.
/// see examples of its usage in the unit tests.
@interface DYContainer : DYNode
D_INIT_AND_NEW_UNAVAILABLE

@property (nonatomic, strong) DYEdgeInsets *paddings;
@property (nonatomic, assign) DYContainerDirection direction;
@property (nonatomic, assign) DYAlignment alignment;
@property (nonatomic, strong) DYSpacing *horizontalSpacing;
@property (nonatomic, strong) DYSpacing *verticalSpacing;
@property (nonatomic, strong) NSString *identifier;

@property (nonatomic, readonly, copy) NSArray<DYNode __kindof *> *children;

- (void)addChild:(DYNode __kindof *)child;
- (void)removeChild:(DYNode __kindof *)child;

/// This will perform layout on the container if there are pending layout changes.
/// Note that you usually do not need to call this as any changes to properties will
/// trigger layout eventually, but you may need to call this to do it at a certain time.
- (void)layoutIfNeeded;

/// This can only be called on the root and only if it uses fixed or auto sizing.
/// You should only need this if you need to propagate the computed size up to something else.
- (CGSize)rootSizeComputingIfNecessary;

@end

NS_ASSUME_NONNULL_END
