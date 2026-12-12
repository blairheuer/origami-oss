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

#import <EditorLib/DEPatchViewLayout.h>
#import <Utils/DDefines.h>

@class DEComposition;
@class DEPatchContainer;

NS_ASSUME_NONNULL_BEGIN

/**
 The layout delegate for laying out a container's patches without a patch editor: it answers from the model what
 DEPatchEditorView answers from its state (component order, wireless broadcasters, the layer a binding targets).
 */
D_FINAL_CLASS
@interface DEModelPatchViewLayoutDelegate : NSObject <DEPatchViewLayoutDelegate>

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithContainer:(DEPatchContainer *)container
                      composition:(DEComposition *)composition NS_DESIGNATED_INITIALIZER;

@end

NS_ASSUME_NONNULL_END
