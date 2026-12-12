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

#ifndef DE_DELayerResizing_h
#define DE_DELayerResizing_h

#include <tuple>

#import <CanvasLib/DELayerHandle.h>
#import <Model/DEValueType.h>

NS_ASSUME_NONNULL_BEGIN

@interface DELayerResizing : NSObject

D_INIT_AND_NEW_UNAVAILABLE

typedef std::tuple<CGRect, DELayerHandle> CGRectAndDELayerHandleTuple;

+ (CGRectAndDELayerHandleTuple)rectForResizingBoundingRect:(CGRect)initialBoundingRect
                                            draggingHandle:(DELayerHandle)handle
                                                        to:(CGPoint)translation
                                            maintainAspect:(BOOL)maintainAspect
                                              mirrorResize:(BOOL)mirrorResize
                                                  rotation:(DEFloatVec3)rotation
                                                     pivot:(CGPoint)pivot
                                                     scale:(CGVector)scale
                                                 zoomScale:(CGFloat)zoomScale;

@end

NS_ASSUME_NONNULL_END

#endif // DE_DELayerResizing_h
