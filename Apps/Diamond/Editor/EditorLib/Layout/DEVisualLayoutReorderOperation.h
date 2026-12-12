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

#import <EditorLib/DEVisualLayoutInterface.h>
#import <Model/DEIdentifier.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

D_FINAL_CLASS
@interface DEVisualLayoutReorderOperation : NSObject

D_INIT_AND_NEW_UNAVAILABLE
+ (instancetype)operationWithDelegate:(id<DEVisualLayoutInterface>)delegate
                        fromSelection:(NSArray<NSNumber *> *)selection;

- (void)startLayoutReordering;
- (void)commitLayoutReordering;
- (void)cancelLayoutReordering;

/**
 Uses the mouse position to change the displayed drag state. Returns YES if a new drag state is displayed.
 */
- (BOOL)updateMousePosition:(CGPoint)p;

@property (nonatomic, readonly) BOOL hasCases;

@end

NS_ASSUME_NONNULL_END
