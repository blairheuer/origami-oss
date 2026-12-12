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

#ifndef DE_DELayerHandleView_h
#define DE_DELayerHandleView_h

#import <CanvasLib/DELayerHandlesView.h>
#import <DEView/DEView.h>
#import <Utils/DDefines.h>

@interface DELayerHandleView : NSImageView

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithFrame:(NSRect)frameRect NS_DESIGNATED_INITIALIZER;
D_INIT_WITH_CODER_UNAVAILABLE

@property (nonatomic, assign) DELayerHandle cursorIndex;

@end

#endif // DE_DELayerHandleView_h
