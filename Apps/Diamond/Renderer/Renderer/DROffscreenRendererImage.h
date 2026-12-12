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

#import <Utils/DDefines.h>

@class DRImage;
@class DRRenderer;

NS_ASSUME_NONNULL_BEGIN

/**
 An image of what a renderer shows as Core Animation composites it: 3D transforms, filters, Metal and shader content.
 It is drawn from an offscreen copy, a renderer of the same class on the same evaluator (so it shares its loaded media)
 given the evaluator's current frame and never put in a window, so the renderer on screen is not touched.
 */
D_FINAL_CLASS
@interface DROffscreenRendererImage : NSObject

D_INIT_AND_NEW_UNAVAILABLE

/// Calls `completion` on the main thread, with nil when there is nothing to draw.
+ (void)imageOfRenderer:(DRRenderer *)renderer
                  scale:(CGFloat)scale
             completion:(void (^)(DRImage *_Nullable image))completion;

@end

NS_ASSUME_NONNULL_END
