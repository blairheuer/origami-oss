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

#import <DebugCore/DDebugCommand.h>

#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wswitch-default"

#import <Engine/core/engine.h>
#import <Engine/evaluator/IDebugEvaluator.h>

#pragma clang diagnostic pop

@class DEEditor;
@class DEEditorViewController;
@class DEEngineBridge;
@class DEModelController;

NS_ASSUME_NONNULL_BEGIN

@protocol DEEditorDebugCommandInfo <NSObject>
@property (nonatomic, readonly, weak) DEEditorViewController *editorViewController;
@property (nonatomic, readonly, weak) DEEditor *editor;
@property (nonatomic, readonly, weak) DEModelController *modelController;

- (void)configureWithEditorViewController:(DEEditorViewController *)editor
                          modelController:(DEModelController *)modelController;

@end

/**
 A debug command that provides more context from the editor. If you are writing
 a command that's editor specific then you should subclass from this
 */
@interface DEEditorDebugCommand : DDebugCommand <DEEditorDebugCommandInfo>

/// Helper for debug commands to get the engine.
- (std::shared_ptr<const diamond::engine::Engine>)engineFromContext:(id<DDebugExecutionContext>)context;

/// Returns a pointer to the engine bridge.
- (DEEngineBridge *)engineBridgeFromContext:(id<DDebugExecutionContext>)context;

/// Returns a pointer to the evaluator.
- (diamond::engine::IDebugEvaluator *)debugEvaluatorWithContext:(id<DDebugExecutionContext>)context;

@end

NS_ASSUME_NONNULL_END
