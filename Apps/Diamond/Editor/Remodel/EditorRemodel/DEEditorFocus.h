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

#import <EditorUtils/DEEditorDefines.h>
#import <Model/DEIdentifier.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

D_FINAL_CLASS
@interface DEEditorFocus : NSObject <NSCopying>

@property (nonatomic, readonly) DEEditorResponder responder;
@property (nonatomic, readonly) DEEditorFocusTarget target;
@property (nonatomic, readonly, copy) NSArray<NSNumber *> *selectedPatches;
@property (nonatomic, readonly) DEIdentifier selectedPort;
@property (nonatomic, readonly) NSUInteger selectedPortComponent;
@property (nonatomic, readonly) DEIdentifier selectedCanvasState;
@property (nonatomic, readonly) NSRange selectedTextRange;
@property (nullable, nonatomic, readonly, copy) id context;

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithResponder:(DEEditorResponder)responder
                           target:(DEEditorFocusTarget)target
                  selectedPatches:(NSArray<NSNumber *> *)selectedPatches
                     selectedPort:(DEIdentifier)selectedPort
            selectedPortComponent:(NSUInteger)selectedPortComponent
              selectedCanvasState:(DEIdentifier)selectedCanvasState
                selectedTextRange:(NSRange)selectedTextRange
                          context:(nullable id)context NS_DESIGNATED_INITIALIZER NS_SWIFT_NONISOLATED;

@end

NS_ASSUME_NONNULL_END
