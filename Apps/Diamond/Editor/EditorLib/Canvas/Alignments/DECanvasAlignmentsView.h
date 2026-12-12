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

#ifndef DE_DECanvasAlignmentsView_h
#define DE_DECanvasAlignmentsView_h

#import <DEView/DEView.h>
#import <Utils/DDefines.h>
#import <ViewUtils/DESizable.h>

@protocol DECanvasAlignmentProtocol;

/**
 Displays a horizontal row of buttons to align items in canvas. Actions are sent up the responder chain.
 Conform to DECanvasAlignmentsResponder to respond to them
 */
D_FINAL_CLASS
@interface DECanvasAlignmentsView : DEView <DESizable>

D_INIT_AND_NEW_UNAVAILABLE
D_INIT_WITH_CODER_UNAVAILABLE
D_INIT_WITH_FRAME_UNAVAILABLE

- (instancetype)initWithHandler:(id<DECanvasAlignmentProtocol>)handler NS_DESIGNATED_INITIALIZER;

- (void)setDisabledState:(BOOL)disabled;

/**
 Used to validate what items are enabled/disabled
 */
@property (nonatomic, assign) NSUInteger numberOfSelectedLayers;

@end

#endif // DE_DECanvasAlignmentsView_h
