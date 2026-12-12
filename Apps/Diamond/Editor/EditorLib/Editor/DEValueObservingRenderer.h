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
#import <Renderer/DREvaluator.h>
#import <Renderer/DREvaluatorRenderer.h>
#import <Utils/DDefines.h>

@class DEEngineValueObserverContext;
@class DEModelController;
@class DRDisplayLink;

NS_ASSUME_NONNULL_BEGIN

/**
 This is how we observe values in the Viewer (or a main component Evaluator) to be shown in the patch graph.

 DEEditor creates a DEValueObservingRenderer which is set up the observe in the right scope. When the values
 come back they are passed to DEPortValuesManager so observers can see the dynamic value. (Note that all static
 values are already in DEPortValuesManager, this observer class is just for dynamic values.)

 Along with values, other information about execution such as backwards edges, console messages, etc. are also
 observed using this class.

 This is done as a Renderer so that it can keep an Evaluator running even if the other Renderers are offscreen.
 */
D_FINAL_CLASS
@interface DEValueObservingRenderer : NSObject <DREvaluatorRenderer>

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithEvaluatorID:(DEIdentifier)evaluatorID
                    modelController:(DEModelController *)modelController NS_DESIGNATED_INITIALIZER;

@property (atomic, copy) DEEngineValueObserverContext *valueObserverContext;

@property (atomic, readwrite) BOOL paused;

@property (nonatomic, readonly, weak) DEModelController *modelController;

- (void)startRunning:(DRDisplayLink *)displayLink;
- (void)stopRunning;

/*
 This can be set in a testing environment. It will be called on the main thread the next time the values are updated.
 */
@property (nullable, atomic, copy) void (^test_valuesUpdatedCompletion)();

@end

NS_ASSUME_NONNULL_END
