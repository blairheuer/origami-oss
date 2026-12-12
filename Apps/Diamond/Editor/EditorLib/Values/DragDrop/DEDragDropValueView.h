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

#import <DEView/DEView.h>
#import <EditorLib/DEDragDropValueHandler.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

@class DEValue;
@protocol DEDragDropValueViewDelegate;

/**
 Helper view which can be used to provide a drop target for port values. The drop handler
 can be changed out to support different types of dropped values
 */
@interface DEDragDropValueView : DEView
D_INIT_AND_NEW_UNAVAILABLE
D_INIT_WITH_CODER_UNAVAILABLE
D_INIT_WITH_FRAME_UNAVAILABLE

- (instancetype)initWithFrame:(CGRect)frame
                     delegate:(id<DEDragDropValueViewDelegate>)delegate
                  dropHandler:(id<DEDragDropValueHandler>)dropHandler NS_DESIGNATED_INITIALIZER;

@end

@protocol DEDragDropValueViewDelegate <NSObject>
- (void)dragDropView:(DEDragDropValueView *)view didDropValue:(DEValue *)value;
@end

NS_ASSUME_NONNULL_END
