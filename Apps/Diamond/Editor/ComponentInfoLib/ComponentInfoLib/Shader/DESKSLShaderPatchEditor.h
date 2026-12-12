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

#import <ComponentInfoLib/DESKSLCompiler.h>
#import <Model/DEIdentifier.h>
#import <Utils/DDefines.h>

@class DEEditor;
@class DEInsertionModel;
@class DEPatchInstance;
@class DEPatchEditorDataShaderPrompt;
@protocol DEEditorControllerInterface;

NS_ASSUME_NONNULL_BEGIN

/**
 * Non-UI helper for loading, compiling, and applying shader edits to a shader
 * layer patch.
 */
@interface DESKSLShaderPatchEditor : NSObject

D_INIT_AND_NEW_UNAVAILABLE

+ (NSString *)loadShaderSourceForPatchIdentifier:(DEIdentifier)patchIdentifier
                                          editor:(DEEditor *)editor
                                 editorInterface:(id<DEEditorControllerInterface>)editorInterface;

/// The default/boilerplate shader source for a shader patch (the source port's
/// default value). Used to detect customization and to reset.
+ (NSString *)defaultShaderSourceForPatchIdentifier:(DEIdentifier)patchIdentifier editor:(DEEditor *)editor;

+ (DESKSLCompilationResult *)compileAndApplySource:(NSString *)source
                                 toPatchIdentifier:(DEIdentifier)patchIdentifier
                                            editor:(DEEditor *)editor;

/// The change that stores `source` and its compilation on the shader layer `patch` in `insertionModel`'s container, as
/// compileAndApplySource: does: the SKSL source, and when it compiled the Metal source, the uniforms and the uniform inputs.
/// Nil when `patch` is not a shader layer.
+ (nullable DEInsertionModel *)insertionModel:(DEInsertionModel *)insertionModel
                              byStoringSource:(NSString *)source
                                  compilation:(DESKSLCompilationResult *)compilation
                                     forPatch:(DEPatchInstance *)patch;

/// Persist the AI prompt history for a shader patch into its editor data. The
/// shader source itself stays in the SHADER_SKSL_SOURCE port.
+ (void)storeShaderPrompt:(DEPatchEditorDataShaderPrompt *)prompt
       forPatchIdentifier:(DEIdentifier)patchIdentifier
                   editor:(DEEditor *)editor;

@end

NS_ASSUME_NONNULL_END
