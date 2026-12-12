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
#import <QuartzCore/QuartzCore.h>

#import <Renderer/DRCALayer.h>
#import <Utils/DDefines.h>
#import <diamond/foundation/types.h>

NS_ASSUME_NONNULL_BEGIN

/// A Liquid-Glass *container*: one backdrop + one shared signed-distance field
/// whose silhouette is the union of its child element shapes, so adjacent
/// elements merge (metaball smooth-union).
///
/// Unlike DRReflectiveLayer (a single self-contained glass whose one element is
/// its own rect), this renders ONE shared glass material (backdrop + highlight)
/// sized to the container, and drives its silhouette from `childShapes` — one
/// entry per participating element layer. The material carries calibrated-to-Apple
/// defaults independent of DRReflectiveLayer, so existing prototypes are untouched.
///
/// The renderer gathers the frames of the container's element-type
/// children and sets `childShapes`; this layer rebuilds the merged glass from them.
@interface DRReflectiveContainerLayer : DRCALayer

D_INIT_AND_NEW_UNAVAILABLE

/// One dictionary per participating element, in the container's coordinate space.
/// Keys: @"x", @"y" (top-left, points), @"w", @"h" (size, points), @"corner"
/// (corner radius, points), @"px", @"py" (pivot, 0-1) — all NSNumber; and an
/// optional @"transform" (NSValue<CATransform3D>) applied about the pivot, present
/// only when the element is rotated/scaled. Setting this rebuilds the merged field.
@property (nonatomic, copy) NSArray<NSDictionary<NSString *, id> *> *childShapes;

/// Smooth-union blend radius for the merge. Maps ~1:1 to UIGlassContainerEffect.spacing.
@property (nonatomic, assign) CGFloat smoothness;

/// Gaussian softening radius (points) applied to the merged field. 0 disables it.
/// Only has an effect on iOS/macOS 26.1+ (the underlying property was added then).
@property (nonatomic, assign) CGFloat gaussianRadius;

/// Shared glass material props (e.g. `reflectiveProps`, `highlightProps` sub-maps),
/// routed to the merged base + highlight subtrees via the bundled propRouting table.
/// Mirrors DRReflectiveLayer.props; applied on top of the baked calibration.
@property (nullable, nonatomic, copy) NSDictionary<NSString *, id> *props;

/// Tints the merged glass, filling the merged silhouette (neck included) via a
/// fill effect composited beneath the glass. Transparent (alpha 0, the default)
/// installs no fill at all — the container is byte-identical to an untinted one.
/// Named `tintColor` (not `backgroundColor`) to avoid clashing with CALayer's own
/// `backgroundColor`; the container patch drives it from the standard Background port.
@property (nonatomic, assign) diamond::engine::FloatVec4 tintColor;

/// The container's private glass sublayers (base, then highlight; bottom-to-top).
/// The renderer host keeps these below the container's model children so content
/// composites on top of the glass.
@property (nonatomic, readonly) NSArray<CALayer *> *glassSublayers;

@end

NS_ASSUME_NONNULL_END
