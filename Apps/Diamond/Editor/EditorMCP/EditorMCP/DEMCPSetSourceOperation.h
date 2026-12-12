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

#import <EditorMCP/DEMCPEditOperation.h>
#import <Utils/DDefines.h>

@class DEMCPEditRun;
@class DEPatchContainer;
@class DEPatchInstance;

NS_ASSUME_NONNULL_BEGIN

/// `{ "op": "setSource", "id": …, "source": … }`: a JavaScript patch's script (shared by every patch using the same script
/// file, as in the in-app script editor) or a Shader layer's SKSL. A script that does not define a patch, or a shader
/// that does not compile, fails with the error.
D_FINAL_CLASS
@interface DEMCPSetSourceOperation : NSObject <DEMCPEditOperation>

/// What the operation does once it found the patch: a message when the source cannot be used.
+ (nullable NSString *)setSource:(NSString *)source
                         ofPatch:(DEPatchInstance *)patch
                     inContainer:(DEPatchContainer *)container
                             run:(DEMCPEditRun *)run;
@end

NS_ASSUME_NONNULL_END
