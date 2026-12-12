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

#import "DEEditorDebugCommand.h"

#import <EditorLib/DEDocument.h>
#import <Engine/core/engine.h>
#import <Engine/evaluator/IDebugEvaluator.h>
#import <EngineBridge/DEEngineBridge.h>
#import <Utils/DESafeAccess.h>

#import "DEEditorViewController.h"

@implementation DEEditorDebugCommand

@synthesize editorViewController = _editorViewController;
@synthesize editor = _editor;
@synthesize modelController = _modelController;

- (void)configureWithEditorViewController:(DEEditorViewController *)editor
                          modelController:(DEModelController *)modelController
{
  _editorViewController = editor;
  _editor = editor.editor;
  _modelController = modelController;
}

- (DEEngineBridge *)engineBridgeFromContext:(id<DDebugExecutionContext>)context
{
  DEDocument *const document = DESafeCastToClass(context.currentDocument, DEDocument);
  return document.engineBridge;
}

- (std::shared_ptr<const diamond::engine::Engine>)engineFromContext:(id<DDebugExecutionContext>)context
{
  const auto engineBridge = [self engineBridgeFromContext:context];
  return engineBridge ? engineBridge.engine : nullptr;
}

- (diamond::engine::IDebugEvaluator *)debugEvaluatorWithContext:(id<DDebugExecutionContext>)context
{
  if (const auto engine = [self engineFromContext:context]) {
    return engine->debugEvaluator(diamond::engine::DefaultEvaluatorID);
  }
  return nullptr;
}

@end
