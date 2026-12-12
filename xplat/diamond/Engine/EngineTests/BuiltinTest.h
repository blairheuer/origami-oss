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

#pragma once

#include <memory>

#import <XCTest/XCTest.h>

#include <diamond/foundation/ExecPatch.h>
#include <diamond/foundation/graph.h>
#include <diamond/foundation/map_view_output.h>
#include <diamond/foundation/value.h>
#include <folly/container/F14Set-fwd.h>
#include "../Engine/builtins/BuiltinRegistry.h"
#include "../Engine/builtins/prototype.h"
#include "../Engine/evaluator/IRendererBridgeEvaluator.h"

/**
 * Abstracts away the boilerplate of setting up a single patch for evaluation.
 *
 * Example:
 *
 * Create derived class from BuiltinTest:
 *
 * @interface SplitterTest : BuiltinTest
 *
 * Make sure to overwrite patchPrototypeImpl and builtin methods with the
 * appropriate return values for the patch you're working with:
 *
 * - (Builtin)builtin {
 *   return Builtin::SPLITTER;
 * }
 *
 * - (std::unique_ptr<PatchPrototype>)patchPrototypeImpl {
 *   return new SplitterPatch;
 * }
 *
 * Then write your tests:
 *
 * - (void)testSplitterPropagatesValues {
 *   [self setInputValue:Value(1.0) forPortTag:SplitterPatch::Ports::INPUT];
 *   [self evaluate];
 *   Value outputValue = [self
 * getOutputValueForPortTag:SplitterPatch::Ports::RESULT]; XCTAssertEqual(1.0,
 * (Float)outputValue);
 * }
 */
@interface BuiltinTest : XCTestCase

// Derived classes neeed to implement this two methods:;
- (diamond::engine::Builtin)builtin;
- (std::unique_ptr<diamond::engine::PatchPrototype>)patchPrototypeImpl;

- (const std::shared_ptr<diamond::engine::BuiltinRegistry>&)registry;
/// The evaluator, as renderer bridges see it (value observation, snapshots).
- (const std::shared_ptr<diamond::engine::IRendererBridgeEvaluator>&)
    rendererBridgeEvaluator;
- (diamond::engine::PatchPrototype*)patchPrototype;

/// Derived classes can override this to change the default initial patch.
- (void)setInitialPatch;

- (void)setPatch:(diamond::engine::Patch)patch;
- (void)setPatchWithoutAddingIDs:(const diamond::engine::Patch&)patch
                          asRoot:(BOOL)asRoot;
- (void)setPatchWithoutAddingIDs:(const diamond::engine::Patch&)patch
        asComponentWithPrototype:(const std::string&)prototype;

- (void)setInputValue:(diamond::engine::Value)value
           forPortTag:(diamond::engine::PortTag)tag;
- (void)setInputValue:(diamond::engine::Value)value
       forPortAtIndex:(size_t)index;
- (void)setInputValue:(diamond::engine::Value)value
            forPortID:(diamond::engine::PortID)portIdent;

- (const diamond::engine::Value&)getInputValueForPortID:
    (diamond::engine::PortID)portID;
- (const diamond::engine::Value&)
    getInputValueForPortID:(diamond::engine::PortID)portID
                 onPatchID:(diamond::engine::PatchID)patchID;
- (const diamond::engine::Value&)getOutputValueForPortID:
    (diamond::engine::PortID)portID;
- (const diamond::engine::Value&)
    getOutputValueForPortID:(diamond::engine::PortID)portID
                  onPatchID:(diamond::engine::PatchID)patchID;
- (const diamond::engine::Value&)getOutputValueForPortTag:
    (diamond::engine::PortTag)tag;
- (const diamond::engine::Value&)
    getOutputValueForPortTag:(diamond::engine::PortTag)tag
                   onPatchID:(diamond::engine::PatchID)patchID;

- (void)evaluate;

- (const diamond::engine::Patch&)getPatch;
- (const diamond::engine::ExecPatch&)getExecPatchWithID:
    (diamond::engine::ID)identifier;
- (const diamond::engine::ExecPatch&)getExecPatch;

/// Sets the frame rate for evaluation.
- (void)setFrameRate:(diamond::engine::Float)frameRate;

/// Replaces the Map View outputs used for evaluation.
- (void)setMapViewOutputs:
    (const diamond::engine::MapViewOutputMap&)mapViewOutputs;

/// Advances the mock time by one frame (1/frameRate seconds).
- (void)advanceOneFrame;

/// Advances the mock time by the specified duration in milliseconds.
- (void)advanceTime:(std::chrono::milliseconds)duration;

@end
