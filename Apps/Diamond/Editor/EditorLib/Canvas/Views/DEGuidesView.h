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

#ifndef DE_DEGuidesView_h
#define DE_DEGuidesView_h

#import <DEView/DEView.h>
#import <EditorLib/DESnappingGuide.h>
#import <Utils/DDefines.h>

@interface DEGuidesView : DEView

D_INIT_AND_NEW_UNAVAILABLE

D_INIT_WITH_CODER_UNAVAILABLE

@property (nonatomic, copy) NSArray<DESnappingGuide *> *guides;

@property (nonatomic, assign) CGAffineTransform coordinateTransform;

@end

#endif // DE_DEGuidesView_h
