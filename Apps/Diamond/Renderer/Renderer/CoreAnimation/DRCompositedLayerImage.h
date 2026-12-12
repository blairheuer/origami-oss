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

#import <QuartzCore/QuartzCore.h>

#import <RendererBase/DRImage.h>

NS_ASSUME_NONNULL_BEGIN

/**
 An image of `layer` and its sublayers as Core Animation composites them: 3D transforms, filters and Metal content
 included, which `-renderInContext:` leaves out. CARenderer draws the tree into a Metal texture that is read back. A
 layer with a superlayer is moved under a capture root and back, which a layer on screen does not survive well (Metal
 layers lose what they show): use it for layers that are not on screen, as DROffscreenRendererImage does.

 @param scale pixels per point.
 @return nil when the layer is empty or Metal is unavailable.
 */
DRImage *_Nullable DRCompositedLayerImage(CALayer *layer, CGFloat scale);

NS_ASSUME_NONNULL_END
