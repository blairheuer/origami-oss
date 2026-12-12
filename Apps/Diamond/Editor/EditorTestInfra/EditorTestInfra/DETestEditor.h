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

#import <memory>

// Many of these are commonly needed in tests, so for convenience we import them here even when we could forward-declare them
#import <DEDevice/DEDeviceInfo.h>
#import <EditorLib/DECanvasPropertyValuesInterface.h>
#import <EditorLib/DECanvasValues.h>
#import <EditorLib/DEEditor.h>
#import <EditorLib/DEEditorFocus+Constructors.h>
#import <EditorLib/DEInsertionModel+Mutations.h>
#import <EditorLib/DEModelController.h>
#import <EditorLib/DEPatchLibrary.h>
#import <EditorLib/DERendererInspector+Utils.h>
#import <EditorUtils/DEUndoManager.h>
#import <Engine/composition/composition.h>
#import <Engine/execution/ExecComposition.h>
#import <Model/DEPatchAndValuesModel.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPatchModel+Utils.h>
#import <Model/DEPortModel.h>
#import <Utils/DDefines.h>

#import "DEComposition+TestUtils.h"
#import "DERendererTestUtils.h"
#import "DTComposition.h"

NS_ASSUME_NONNULL_BEGIN

/**
 Struct to modify the initialization configuration of TestEditor.

 useRenderer is a boolean to indicate if a renderer should be created for the editor, the default is YES.
 createBindingState a boolean to indicate if the testEditor needs to create a binding state, the default is YES.
 rendererTimeout is a float value in seconds that indicates when a renderer is used the maximum time it will wait for an answer, the default time is 3s.
 */
struct DETestEditorSettings {
  BOOL useRenderer = YES;
  BOOL stepFirstFrame = YES;
  BOOL createBindingState = YES;
  BOOL shouldRenderDisabledArtboards = NO; // Enabling this option if you want to configure things to run like Canvas.
  CGFloat rendererTimeout = 3.;
  id<DEModelObserver> modelObserver = nil;
  id<DEEditorObserver> editorObserver = nil;
  NSString *systemMakerIdentifier = nil;
  // If this is enabled, then components will have component references generated for them.
  // This exists so that we can manually turn it off in tests for migrations.
  BOOL shouldGenerateComponentReferences = YES;
};

enum DEConflictRecoveryOption {
  CreateNewComponent = 0,
  AcceptExistingComponent = 1,
  AcceptIncomingComponent = 2,
  CancelOption = 3,
};

class DTComposition;

namespace diamond::engine {
class Engine;
}

@class DEPatchLibrary;
@class DEPortBindingsState;
@class DETestRenderer;
@class XCTestCase;

@interface DETestEditor : NSObject <DECanvasPropertyValuesInterface, DECanvasValues>

D_INIT_AND_NEW_UNAVAILABLE

+ (instancetype)editorFromTestComposition:(DTComposition &)testComposition
                                     test:(XCTestCase *)test
                                    error:(NSError **)error;

+ (instancetype)editorFromTestComposition:(DTComposition &)testComposition
                                 settings:(const DETestEditorSettings &)settings
                                     test:(XCTestCase *)test
                                    error:(NSError **)error;

+ (instancetype)editorFromTestComposition:(DTComposition &)testComposition
                                  systems:(const std::vector<DTSystem> &)systems
                                 settings:(const DETestEditorSettings &)settings
                                     test:(XCTestCase *)test
                                    error:(NSError **)error;

@property (nonatomic, readonly) DEEditor *editor;

@property (nonatomic, readonly) DEModelController *modelController;

@property (nonatomic, readonly) DEPatchLibrary *patchLibrary;

@property (nullable, nonatomic, readonly) DETestRenderer *renderer;

@property (nonnull, nonatomic, readonly) DERendererInspector *rendererInspector;

@property (nullable, nonatomic, copy) DEPortBindingsState *bindingsState;

- (const std::shared_ptr<diamond::engine::Engine> &)engine;

/// If DEEditor asks to present a recoverable error, it will be available here during recovery.
@property (nonatomic, readonly, strong) NSError *_Nullable currentRecoverableError;

/// The patches the editor last asked to frame (-[DEEditorDelegate editor:revealPatches:]), or nil.
@property (nullable, nonatomic, readonly, copy) NSArray<NSNumber *> *revealedPatches;

/**
 Steps into the renderer/evaluator and also waits
 for the modelController to be updated with the dynamic values after execution
 The timeout is defined in the creation of this object in Settings.
 */
- (void)evaluateAndWaitEditorUpdate:(XCTestCase *)test;

- (void)recoverNextErrorBySelectingOption:(DEConflictRecoveryOption)nextErrorRecoveryOption;

- (diamond::engine::RenderState)getRenderState;
@end

NS_ASSUME_NONNULL_END
