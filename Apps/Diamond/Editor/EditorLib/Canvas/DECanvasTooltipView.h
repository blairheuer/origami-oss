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

#ifndef DE_DECanvasTooltipView_h
#define DE_DECanvasTooltipView_h

#import <vector>

#import <DEView/DEView.h>
#import <EditorLib/DECanvasTooltipInfoLine.h>
#import <Utils/DDefines.h>

/// Renders a tooltip over canvas with the given lines at the given location.
D_FINAL_CLASS
@interface DECanvasTooltipView : DEView

D_INIT_AND_NEW_UNAVAILABLE
D_INIT_WITH_CODER_UNAVAILABLE

@property (nonatomic, assign) std::vector<DECanvasTooltipInfoLine> lines;

@end

#endif // DE_DECanvasTooltipView_h
