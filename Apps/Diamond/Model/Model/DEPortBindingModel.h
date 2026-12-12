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
#import <utility>

#import <Foundation/Foundation.h>

#import <Model/DEIdentifier.h>
#import <Model/DEPatchPortPair.h>

static const NSUInteger DEMaxComponentCount = 4;

@class DEBuiltinInstance;
@class DEPatchContainer;
@class DEPatchInstance;
@class DEPortBindingReadWriteInfo;
@class DEPortModel;

NS_ASSUME_NONNULL_BEGIN

/**
 A port binding model is related to a blue binding patch in the patch editor. It provides information about a connection
 into a layer port.

 Some rules about binding models:
   - A port binding model can either be for the entire port, or the component of a port (e.g. Position X).
   - Bindings will always have a visible patch and may also have a hidden vector patch to merge components
 */
@interface DEPortBindingModel : NSObject <NSCopying>

#pragma mark - Initialization

/**
 Creates a new binding model

 @param layerPort The layer port that this binding is connected to
 @param layerPatch The patch that owns the layerPort port
 @param container The parent of layerPatch
 @return A new binding model for a whole port binding or nil if there's no binding.
 */
+ (nullable instancetype)modelWithLayerPort:(DEPortModel *)layerPort
                                 layerPatch:(DEPatchInstance *)layerPatch
                                onContainer:(DEPatchContainer *)container;

#pragma mark - Binding Information

/**
 Returns the original layer port. This shouldn't be used to write to. Values should be written through DEPortValuesManager
 to ensure they are set on the correct ports
 */
@property (nonatomic, readonly, copy) DEPortModel *layerPort;

/**
 Returns the original layer patch.
 */
@property (nonatomic, readonly, copy) DEPatchInstance *layerPatch;

/**
 If this is a component binding then this will return the patch used to merge each component value back together into the whole port value
 */
@property (nonatomic, readonly, copy) DEPatchInstance *hiddenVectorPatch;

/**
 Is this an entire port binding or a component binding?
 */
@property (nonatomic, readonly, assign) BOOL isBoundToEntirePort;

/**
 Is this an output binding?
 */
@property (nonatomic, readonly, assign) BOOL isOutputBinding;

/**
 Check if a particular component is bound - this number should be less than DEMaxComponentCount

 @param component The component to check for
 @return YES or NO depending on if this particular component is bound
 */
- (BOOL)componentBound:(NSUInteger)component;

/**
 Is this port bound in any way? Entire port or component.
 */
@property (nonatomic, readonly, assign) BOOL isBoundToEntirePortOrComponent;

#pragma mark - Binding Patch Information

/**
 Returns the binding patch for whole port bindings.

 @return A patch model for the port binding patch (e.g. a Splitter with a new prototype). Nil if none.
 */
- (nullable DEBuiltinInstance *)patchRepresentingBindingForEntirePort;

/**
 Returns the binding patch for the specified component binding.

 @param component The component to look for.
 @return A patch model for the port binding patch (e.g. a Splitter with a new prototype). Nil if none.
 */
- (nullable DEBuiltinInstance *)patchRepresentingBindingForPortComponent:(NSUInteger)component;

#pragma mark - Target Ports

/**
 Returns the port at the end of the chain of binding patches for the given component (or NSNotFound for whole port)

 @param component The component to ask about. If NSNotFound is passed and this is NOT a whole port binding this will assert (and vice versa)
 @return A struct containing the port that is at the end of the chain of binding patches (Usually the layer port or an input into a vector patch) and the patch model owning the port
 */
- (const std::optional<DEPatchPortPair>)targetPortAndPatchForComponent:(NSUInteger)component;

#pragma mark - Read/Write/Observe Information

/**
 Convenience method to get the port for a component (or NSNotFound) that should be read/written/observed.
 The methods below do the same thing but are more specific so you need to ask what type of binding this is first

 @param component The component, or NSNotFound for the whole port
 @return A port model (which may just be the layer port) that should be read/written/observed.
 */
- (nullable DEPortModel *)portForComponent:(NSUInteger)component;

/**
 Asks what port should be used to read/write/observe for changes. If this binding
 isn't a whole port binding then this method will assert and you should instead use -portRepresentingLayerPortComponent:

 @return A port model which should be used to read/write/observe
 */
- (nullable DEPortModel *)portRepresentingLayerPort;

/**
 Same as above but asks about an individual component, rather than the whole port

 @param component The component of the port you are interested in
 @return A port model which should be used to read/write/observe
 */
- (nullable DEPortModel *)portRepresentingLayerPortComponent:(NSUInteger)component;

/**
 Returns the raw read/write info model. This model can tell you information about what ports represent the layer port.

 @return An instance of DEPortBindingReadWriteInfo. This can just be a proxy for the layer port.
 */
- (DEPortBindingReadWriteInfo *)readWriteInfoModel;

@end

NS_ASSUME_NONNULL_END
