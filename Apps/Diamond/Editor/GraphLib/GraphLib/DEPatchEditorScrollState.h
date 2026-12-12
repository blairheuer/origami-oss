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

#ifndef DE_DEPatchEditorScrollState_h
#define DE_DEPatchEditorScrollState_h

#import <CoreGraphics/CoreGraphics.h>
#import <Foundation/Foundation.h>

// Simple object to keep track of scroll positions as we go in and out of patch groups
@interface DEPatchEditorScrollState : NSObject <NSCopying>

+ (instancetype)stateWithContentOrigin:(CGPoint)contentOrigin
                           contentSize:(CGSize)contentSize
                        scrollPosition:(CGPoint)scrollPosition;

@property (nonatomic, readonly, assign) CGPoint contentOrigin;
@property (nonatomic, readonly, assign) CGSize contentSize;
@property (nonatomic, readonly, assign) CGPoint scrollPosition;

@end
#endif // DE_DEPatchEditorScrollState_h
