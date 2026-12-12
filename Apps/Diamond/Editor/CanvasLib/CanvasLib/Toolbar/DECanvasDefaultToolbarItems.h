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

#ifndef DE_DECanvasDefaultToolbarItems_h
#define DE_DECanvasDefaultToolbarItems_h

#import <Utils/DDefines.h>

@protocol DECanvasToolbarItem;

#pragma mark - Drawing Tools

/* Provides a drawing tool for groups */
D_EXTERN id<DECanvasToolbarItem> groupToolbarItem();

/* Provides a drawing tool for rectangles */
D_EXTERN id<DECanvasToolbarItem> rectangleToolbarItem();

/* Provides a drawing tool for ovals/circles */
D_EXTERN id<DECanvasToolbarItem> ellipseToolbarItem();

/* Provides a drawing tool for text. Can also be clicked to insert an Auto, Auto text layer */
D_EXTERN id<DECanvasToolbarItem> textToolbarItem();

/* Provides a drawing tool for hit areas */
D_EXTERN id<DECanvasToolbarItem> hitAreaToolbarItem();

#endif // DE_DECanvasDefaultToolbarItems_h
