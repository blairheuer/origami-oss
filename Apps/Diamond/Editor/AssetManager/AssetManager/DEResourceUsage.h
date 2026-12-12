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

#import <Model/DEIdentifier.h>
#import <Utils/DDefines.h>

#import "DEResourceUsageType.h"

@class DEPatchContainer;
@class DEComponent;

NS_ASSUME_NONNULL_BEGIN

D_FINAL_CLASS
@interface DEResourceUsage : NSObject <NSCopying>

/**
 * Asset identifier.
 */
@property (nonatomic, readonly) DEIdentifier opaque;
/**
 * Usage type: Document patch port value, External patch port value, Component preview, etc.
 */
@property (nonatomic, readonly) DEResourceUsageType type;
/**
 * Port ids where this asset is used as a value.
 */
@property (nonatomic, readonly, copy) NSArray<NSNumber *> *ports;
/**
 * Containers (Root and other components) where the asset is used. This container will hold
 * a reference to the patch instances where the asset is used in the patchgraph->patches array.
 */
@property (nonatomic, readonly, copy) NSArray<DEPatchContainer *> *containers;
/**
 * Components Where the asset is used for Documentation preview or as a port default value. The port where is
 * used is added the the ports array, you will have to look at the component inputs and outputs intersected with
 * the ports array to tell which port uses the assert as default value.
 */
@property (nonatomic, readonly, copy) NSArray<DEComponent *> *components;

D_INIT_AND_NEW_UNAVAILABLE

/**
 * @param opaque Asset identifier.
 * @param type Usage type: Document patch port value, External patch port value, Component preview, etc.
 * @param ports Port ids where this asset is used as a value.
 * @param containers Containers (Root and other components) where the asset is used. This container will hold
 *                   a reference to the patch instances where the asset is used in the patchgraph->patches array.
 * @param components Components Where the asset is used for Documentation preview or as a port default value. The port where is
 *                   used is added the the ports array, you will have to look at the component inputs and outputs intersected with
 *                   the ports array to tell which port uses the assert as default value.
 */
- (instancetype)initWithOpaque:(DEIdentifier)opaque
                          type:(DEResourceUsageType)type
                         ports:(NSArray<NSNumber *> *)ports
                    containers:(NSArray<DEPatchContainer *> *)containers
                    components:(NSArray<DEComponent *> *)components NS_DESIGNATED_INITIALIZER NS_SWIFT_NONISOLATED;

@end

NS_ASSUME_NONNULL_END
