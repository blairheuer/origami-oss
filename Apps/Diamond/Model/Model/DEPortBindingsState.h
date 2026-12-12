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

@class DECanvasStateModel;
@class DEPatchContainer;
@class DEPortBindingModel;

NS_ASSUME_NONNULL_BEGIN

/**
 This object represents all bindings in the document, at the current container level. This can be used to get a DEPortBindingModel for a layer port
 which in turn can provide more information about the specific binding
 */
@interface DEPortBindingsState : NSObject <NSCopying>

/**
 Main method to recreate the bindings state. We pass in the old state to allow for caching

 @param currentContainer The current container to work out bindings in
 @param canvasStates The array of canvas states for the composition
 @param oldState The old state so we can compare/cache items
 @return A new bindings state!
 */
+ (instancetype)bindingsStateForCurrentContainer:(DEPatchContainer *)currentContainer
                                    canvasStates:(NSArray<DECanvasStateModel *> *)canvasStates
                                oldBindingsState:(nullable DEPortBindingsState *)oldState;

#pragma mark - Information

@property (nonatomic, readonly, copy) NSArray<NSNumber *> *layersWithBindings;

#pragma mark - Binding Queries

/**
 If a binding exists for this layer port then this will return the binding model, which can be used to get more info about the binding

 @param layerPortId The layer port to find a binding for
 @param layerPatchId The patch containing the layer port
 @return An instance of DEPortBindingModel or nil if no binding exists for this layer port
 */
- (nullable DEPortBindingModel *)bindingForLayerPort:(DEIdentifier)layerPortId onPatch:(DEIdentifier)layerPatchId;

/**
 Returns an array of all bindings for a particular layer

 @param layerPatchId The layer patch to get all bindings from
 @return Either an empty array if there are no bindings or an array of DEPortBindingModel instances
 */
- (NSArray<DEPortBindingModel *> *)bindingsForLayerPatch:(DEIdentifier)layerPatchId;

#pragma mark - Binding/Combiner Status

// Same as above but answers the question more specifically!
- (BOOL)binding:(DEPortBindingModel *)binding hasActiveValueForWholePortInCanvasState:(DEIdentifier)state;
- (BOOL)binding:(DEPortBindingModel *)binding
  hasActiveValueForComponent:(NSUInteger)component
               inCanvasState:(DEIdentifier)state;

@end

NS_ASSUME_NONNULL_END
