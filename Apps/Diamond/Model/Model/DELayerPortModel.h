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

#import <optional>

#import <Foundation/Foundation.h>

#import <Model/DEIdentifier.h>
#import <Model/DEPatchPortPair.h>
#import <Utils/DDefines.h>

@class DEPatchModel;
@class DEPortBindingModel;
@class DEPortModel;

NS_ASSUME_NONNULL_BEGIN

/**
 In certain contexts we need to check the binding model but also fall back to using the raw layer port/patch.
 This model allows you to wrap those items and pass this around instead so logic can be correct regardless of having a binding or not
 */
@interface DELayerPortModel : NSObject

D_INIT_AND_NEW_UNAVAILABLE

/**
 Creates a new layer port model with the layer and port as well as the binding model if one exists

 @param port The layer port for this model to describe
 @param patch The layer patch
 @param bindingModel The binding model for this layer port if one exists
 @return A new model to provide information about a layer port, patch and the binding associated with it
 */
- (instancetype)initWithLayerPort:(DEPortModel *)port
                            patch:(DEPatchModel *)patch
                     bindingModel:(nullable DEPortBindingModel *)bindingModel;

@property (nonatomic, readonly, strong) DEPortModel *layerPort;
@property (nonatomic, readonly, strong) DEPatchInstance *layerPatch;
@property (nullable, nonatomic, readonly, strong) DEPortBindingModel *bindingModel;

/**
 Answers the question of "what is at the end of this binding".
 If there is NO binding model this will resolve to the layer port.
 If there IS a binding then depending on if the whole port is bound it will resolve to the layer port
 OR an input on a hidden patch which is coalescing the values

 @param component The component to check for (or NSNotFound) for the whole port
 @return A patch/port pair
 */
- (const std::optional<DEPatchPortPair>)targetPortAndPatchForComponent:(NSUInteger)component;

/**
 Asks the binding model for this information if we have a binding, or else just return our layer port

 @param component The component to ask about
 @param state The state to get the information in
 @return A port model that's the port that should be used when reading/writing in the specified state
 */
- (nullable DEPortModel *)portForComponent:(NSUInteger)component state:(DEIdentifier)state;

@end

NS_ASSUME_NONNULL_END
