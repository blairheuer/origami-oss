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

#ifndef DE_DEPatchSelectionView_h
#define DE_DEPatchSelectionView_h

#import <DEView/DEView.h>
#import <EditorLib/DEPatchView.h>
#import <Utils/DDefines.h>

@interface DEPatchSelectionView : DEView

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithFrame:(NSRect)frameRect NS_DESIGNATED_INITIALIZER;
D_INIT_WITH_CODER_UNAVAILABLE
- (NSRect)layerFrame;
- (void)resizeAndUpdateVisibilityWithFrame:(NSRect)frame
                            andSearchStyle:(DEPatchSearchStyle)searchStyle
                                  andFocus:(BOOL)focused
                    origamiAISelectionMode:(BOOL)origamiAISelectionMode;

@end
#endif // DE_DEPatchSelectionView_h
