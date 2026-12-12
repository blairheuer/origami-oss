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

#import "DRLayerPropertyConfigurator.h"

#import <algorithm>
#import <optional>

#import <QuartzCore/QuartzCore.h>

#import <Common/DPlatformDefines.h>
#import <DEReportObjC/DEReportObjC.h>
#import <EngineTypeAdapter/NSValue+DAdditions.h>
#import <EngineTypeAdapter/objc_interop.h>
#import <EngineTypeAdapter/unstructuredToObjc.h>
#import <Renderer/DRRendererEngineBridge.h>
#import <RendererBase/DRGradientLayer.h>
#import <RendererBase/DRImage.h>
#import <RendererBase/DRMediaManager.h>
#import <RendererBase/DRShapePaths.h>
#import <Utils/DESafeAccess.h>
#import <diamond/foundation/dmath.h>
#import <diamond/foundation/render_layer_settings_generated.h>
#import <diamond/utils/math.h>

#import "DRCALayer.h"
#import "DRCALayerPropertyState.h"
#import "DRCALayerShapeGeometry.h"
#import "DRCARenderLayerHostPlan.h"
#import "DRRenderer.h"
#import "DRRenderLayerInfo.h"
#import "DRTextLayer.h"

NS_ASSUME_NONNULL_BEGIN

#pragma mark - Helpers

NS_INLINE CGFloat toRadians(diamond::engine::Float degrees)
{
  const CGFloat wcf = M_PI / 180.0;
  return wcf * degrees;
}

NSDictionary<NSString *, id> *reflectiveElementShapeForChild(const diamond::engine::RenderLayer &child)
{
  const double w = child.size.x;
  const double h = child.size.y;
  NSMutableDictionary<NSString *, id> *const shape = [NSMutableDictionary dictionaryWithDictionary:@{
    @"x" : @(child.origin.x - child.pivot.x * w),
    @"y" : @(child.origin.y - child.pivot.y * h),
    @"w" : @(w),
    @"h" : @(h),
    @"corner" : @(child.cornerRadius.valueForComponent(0)),
    @"px" : @(child.pivot.x),
    @"py" : @(child.pivot.y),
    // SDF boolean op index (0 union / 1 subtract / 2 intersect); the container
    // maps it to the recipe's operation string.
    @"operation" : @(child.reflectiveElementOperation),
  }];
  // The merged silhouette is a flat 2D signed-distance field, so only the in-plane
  // transform is meaningful: Z rotation and X/Y scale. Out-of-plane rotation (X/Y),
  // depth scale (Z), and perspective distort the field, so they are intentionally
  // dropped. Composed about the element's pivot anchor; rotate-then-scale mirrors
  // the standard layer transform order for these axes.
  CATransform3D transform = CATransform3DIdentity;
  const CGFloat rotationZ = toRadians(child.rotation.z);
  if (rotationZ != 0.0) {
    transform = CATransform3DRotate(transform, rotationZ, 0.0, 0.0, 1.0);
  }
  if (child.scale.x != 1.0 || child.scale.y != 1.0) {
    transform = CATransform3DScale(transform, child.scale.x, child.scale.y, 1.0);
  }
  if (!CATransform3DIsIdentity(transform)) {
    shape[@"transform"] = [NSValue valueWithCATransform3D:transform];
  }
  return shape;
}

NS_INLINE NSString *toCALineCap(diamond::engine::LineCap cap)
{
  switch (cap) {
    default:
    case diamond::engine::LineCap::Butt:
      return kCALineCapButt;
    case diamond::engine::LineCap::Round:
      return kCALineCapRound;
    case diamond::engine::LineCap::Square:
      return kCALineCapSquare;
  }
}

NS_INLINE NSString *toCALineJoin(diamond::engine::LineJoin join)
{
  switch (join) {
    default:
    case diamond::engine::LineJoin::Miter:
      return kCALineJoinMiter;
    case diamond::engine::LineJoin::Round:
      return kCALineJoinRound;
    case diamond::engine::LineJoin::Bevel:
      return kCALineJoinBevel;
  }
}

NS_INLINE NSString *_Nullable toCABlendModeFilterName(diamond::engine::BlendMode blendMode)
{
  switch (blendMode) {
    case diamond::engine::BlendMode::Normal:
      return nil;
    case diamond::engine::BlendMode::Darken:
      return @"darkenBlendMode";
    case diamond::engine::BlendMode::Multiply:
      return @"multiplyBlendMode";
    case diamond::engine::BlendMode::ColorBurn:
      return @"colorBurnBlendMode";
    case diamond::engine::BlendMode::Lighten:
      return @"lightenBlendMode";
    case diamond::engine::BlendMode::Screen:
      return @"screenBlendMode";
    case diamond::engine::BlendMode::ColorDodge:
      return @"colorDodgeBlendMode";
    case diamond::engine::BlendMode::Overlay:
      return @"overlayBlendMode";
    case diamond::engine::BlendMode::SoftLight:
      return @"softLightBlendMode";
    case diamond::engine::BlendMode::HardLight:
      return @"hardLightBlendMode";
    case diamond::engine::BlendMode::Difference:
      return @"differenceBlendMode";
    case diamond::engine::BlendMode::Exclusion:
      return @"exclusionBlendMode";
    case diamond::engine::BlendMode::Hue:
      return @"hueBlendMode";
    case diamond::engine::BlendMode::Saturation:
      return @"saturationBlendMode";
    case diamond::engine::BlendMode::Color:
      return @"colorBlendMode";
    case diamond::engine::BlendMode::Luminosity:
      return @"luminosityBlendMode";
    case diamond::engine::BlendMode::PlusLighter:
    case diamond::engine::BlendMode::PlusDarker:
      return nil;
    default:
      return nil;
  }
}

NS_INLINE NSArray *_Nullable toLayerEffectFilters(diamond::engine::LayerEffects layerEffects,
                                                  id<DRMediaManager> _Nullable mediaManager,
                                                  DRResourceRequestBlock _Nullable resourceRequestBlock,
                                                  DRResourceReadyBlock _Nullable resourceReadyBlock)
{
  // Layer effects are not applied in the open-source build.
  return nil;
}

static DRCAShapeLayer<DRCALayerStorageProtocol> *createBorderLayer()
{
  DRCAShapeLayer<DRCALayerStorageProtocol> *const borderLayer = [[DRCAShapeLayer alloc] init];
  borderLayer.dr_propertyState = [[DRCALayerPropertyState alloc] init];
  return borderLayer;
}

// Get or create a shape layer mask for a gradient layer
NS_INLINE DRCAShapeLayer *getOrCreateMaskLayer(DRGradientLayer *gradientLayer)
{
  DRCAShapeLayer *maskLayer = DESafeCastToClass(gradientLayer.mask, DRCAShapeLayer);
  if (!maskLayer) {
    maskLayer = [DRCAShapeLayer layer];
    gradientLayer.mask = maskLayer;
  }
  return maskLayer;
}

static void _configureGradientLayerFromGradientColor(DRGradientLayer *gradientLayer,
                                                     const diamond::engine::GradientColor &gradient)
{
  [gradientLayer configureWithGradientColor:gradient];
  setGradientColors(gradientLayer, gradient);
}

// Clear the stroke gradient layer from a shape layer
NS_INLINE void clearStrokeGradientLayer(DRCAShapeLayer *shapeLayer)
{
  if (shapeLayer.dr_strokeGradientLayer) {
    [shapeLayer.dr_strokeGradientLayer removeFromSuperlayer];
    shapeLayer.dr_strokeGradientLayer = nil;
  }
}

// Configure gradient or solid stroke for a shape layer
static void configureGradientStrokeForShapeLayer(DRCAShapeLayer *shapeLayer,
                                                 const diamond::engine::GradientColor &strokeColor,
                                                 CGFloat strokeWidth,
                                                 diamond::LineCap lineCap,
                                                 diamond::LineJoin lineJoin,
                                                 CGFloat strokeStart,
                                                 CGFloat strokeEnd,
                                                 CGSize size,
                                                 diamond::engine::BorderPosition borderPosition)
{
  const bool isGradient = strokeColor.gradientStops.size() > 1;
  if (isGradient) {
    setStrokeColor(shapeLayer, [DRColor clearColor].CGColor);
    shapeLayer.lineWidth = 0;

    // Set up DRGradientLayer as sublayer for stroke
    DRGradientLayer *strokeGradientLayer = shapeLayer.dr_strokeGradientLayer;
    if (!strokeGradientLayer) {
      strokeGradientLayer = [[DRGradientLayer alloc] init];
      strokeGradientLayer.dr_propertyState = [[DRCALayerPropertyState alloc] init];
      shapeLayer.dr_strokeGradientLayer = strokeGradientLayer;
      [shapeLayer addSublayer:strokeGradientLayer];
    }

    // Adjust the frame to account for border potentially extending outside the shape's frame.
    CGFloat adjustment = 0;
    switch (borderPosition) {
      case diamond::engine::BorderPosition::Center:
        // Half of the stroke will extend outside the shape.
        adjustment = strokeWidth / 2;
        break;
      case diamond::engine::BorderPosition::Outside:
        // The stroke will fully extend outside the shape.
        adjustment = strokeWidth;
        break;
      case diamond::engine::BorderPosition::Inside:
      default:
        // The stroke is drawn inside the shape and will not extend.
        adjustment = 0;
        break;
    }

    // Add extra stroke padding for miter joins - miters can extend beyond the stroke width
    // at sharp angles.
    if (lineJoin == diamond::LineJoin::Miter) {
      adjustment += strokeWidth;
    }

    // Expand the gradient layer frame to accommodate the stroke
    const CGRect gradientFrame =
      CGRectMake(-adjustment, -adjustment, size.width + adjustment * 2, size.height + adjustment * 2);

    strokeGradientLayer.frame = gradientFrame;
    _configureGradientLayerFromGradientColor(strokeGradientLayer, strokeColor);

    // Set up stroke's mask
    DRCAShapeLayer *const strokeMaskLayer = getOrCreateMaskLayer(strokeGradientLayer);

    // Translate the path to account for the adjustment and expansion of the frame
    CGAffineTransform pathTransform = CGAffineTransformMakeTranslation(adjustment, adjustment);
    CGPathRef transformedPath = CGPathCreateCopyByTransformingPath(shapeLayer.path, &pathTransform);

    strokeMaskLayer.path = transformedPath;
    strokeMaskLayer.frame = strokeGradientLayer.bounds;
    strokeMaskLayer.lineWidth = strokeWidth;
    strokeMaskLayer.fillColor = nil; // Transparent fill
    strokeMaskLayer.strokeColor = [DRColor whiteColor].CGColor; // Opaque stroke
    strokeMaskLayer.lineCap = toCALineCap(lineCap);
    strokeMaskLayer.lineJoin = toCALineJoin(lineJoin);
    strokeMaskLayer.strokeStart = strokeStart;
    strokeMaskLayer.strokeEnd = strokeEnd;

    CGPathRelease(transformedPath);
  } else {
    // Remove stroke gradient layer if it exists
    clearStrokeGradientLayer(shapeLayer);

    // Apply solid stroke
    setStrokeColor(shapeLayer, strokeColor.getFirstColor());
    shapeLayer.lineWidth = strokeWidth;
    shapeLayer.lineCap = toCALineCap(lineCap);
    shapeLayer.lineJoin = toCALineJoin(lineJoin);
    shapeLayer.strokeStart = strokeStart;
    shapeLayer.strokeEnd = strokeEnd;
  }
}

// Helper that finds the shape layer to use for a shadow on the given layer.
NS_INLINE DRCAShapeLayer *shapeLayerForShadow(CALayer<DRCALayerStorageProtocol> *layer)
{
  if (DRCAShapeLayer *const borderLayer = layer.dr_borderLayer) {
    // If the layer has a border layer associated, use it!
    return borderLayer;
  }

  return DESafeCastToClass(layer, DRCAShapeLayer);
}

#pragma mark - Layer Property Application

void updateRenderLayerInfo(CALayer<DRCALayerStorageProtocol> *layer, const diamond::engine::RenderLayer &renderLayer)
{
  // Make sure that we have an object associated to store info.
  if (layer.dr_renderLayerInfo == nil) {
    layer.dr_renderLayerInfo = [[DRRenderLayerInfo alloc] init];
  }

  // Update with current info.
  [layer.dr_renderLayerInfo updateWithRenderLayer:renderLayer];
}

void configureDefaultLayerPropertiesForLayer(CALayer<DRCALayerStorageProtocol> *layer,
                                             const CGSize &size,
                                             const diamond::engine::RenderLayer &renderLayer,
                                             BOOL matchesEditingTextLayerIdentifier,
                                             BOOL shouldRasterize,
                                             CGFloat screenScale,
                                             const CGSize &screenSize)
{
  using namespace diamond::engine;

  // Set layer properties
  layer.position = diamond::toCGPoint(renderLayer.origin);
  layer.anchorPoint = diamond::toCGPoint(renderLayer.pivot);
  layer.zPosition = diamond::toCGFloat(renderLayer.position.z);
  layer.anchorPointZ = diamond::toCGFloat(renderLayer.pivot.z);
  layer.bounds = (CGRect) {{}, size};
  layer.opacity = diamond::toFloat(renderLayer.opacity);
  layer.masksToBounds = renderLayer.masksToBounds;
  layer.contentsScale = screenScale;

  if (shouldRasterize) {
    layer.rasterizationScale = screenScale;
  }

  // Hide this layer if we are editing text
  layer.hidden = matchesEditingTextLayerIdentifier;

  // Apply transform to layer
  // Skip transform for top-level Perspective Groups - they are containers that only
  // provide perspective via sublayerTransform. If you need to transform a 3D Scene
  // as a 2D element, wrap it in a regular Group.
  const bool isTopLevelPerspectiveGroup =
    (renderLayer.type == diamond::engine::RenderLayerType::SCENE_GROUP) && !renderLayer.isInsideScene3DGroup;
  if (!isTopLevelPerspectiveGroup) {
    setTransform(layer,
                 renderLayer.rotation,
                 renderLayer.scale,
                 renderLayer.position.z,
                 screenSize.width,
                 renderLayer.isInsideScene3DGroup);
  }

  // Apply 3D sublayerTransform for TOP LEVEL Perspective Groups only
  // Only the top-level Perspective Group (not inside another) applies perspective (m34).
  // Nested Perspective Groups and Standard Groups inside can be positioned in 3D but don't add their own perspective.
  if (renderLayer.type == diamond::engine::RenderLayerType::SCENE_GROUP && !renderLayer.isInsideScene3DGroup &&
      renderLayer.perspective > 0) {
    CATransform3D perspectiveTransform = CATransform3DIdentity;
    perspectiveTransform.m34 = -1.0 / renderLayer.perspective;

    // Apply scene rotation
    if (!diamond::math::FloatIsZero(renderLayer.sceneRotation.x)) {
      perspectiveTransform = CATransform3DRotate(perspectiveTransform, toRadians(renderLayer.sceneRotation.x), 1, 0, 0);
    }
    if (!diamond::math::FloatIsZero(renderLayer.sceneRotation.y)) {
      perspectiveTransform = CATransform3DRotate(perspectiveTransform, toRadians(renderLayer.sceneRotation.y), 0, 1, 0);
    }
    if (!diamond::math::FloatIsZero(renderLayer.sceneRotation.z)) {
      perspectiveTransform = CATransform3DRotate(perspectiveTransform, toRadians(renderLayer.sceneRotation.z), 0, 0, 1);
    }

    // Apply scene origin (inverse camera offset - translates the entire scene)
    if (!diamond::math::FloatIsZero(renderLayer.sceneOrigin.x) ||
        !diamond::math::FloatIsZero(renderLayer.sceneOrigin.y) ||
        !diamond::math::FloatIsZero(renderLayer.sceneOrigin.z)) {
      perspectiveTransform = CATransform3DTranslate(perspectiveTransform,
                                                    -diamond::toCGFloat(renderLayer.sceneOrigin.x),
                                                    -diamond::toCGFloat(renderLayer.sceneOrigin.y),
                                                    -diamond::toCGFloat(renderLayer.sceneOrigin.z));
    }

    layer.sublayerTransform = perspectiveTransform;
  } else {
    // Reset sublayerTransform to identity when layer is NOT a top-level Perspective Group.
    // This handles ungrouping: when a Perspective Group is ungrouped, its children
    // may still have cached sublayerTransform from when they were inside the group.
    layer.sublayerTransform = CATransform3DIdentity;
  }
}

void clearBorder(CALayer<DRCALayerStorageProtocol> *layer)
{
  layer.dr_borderLayer.dr_shapePathKey = nil;
  [layer.dr_borderLayer removeFromSuperlayer];
  layer.dr_borderLayer = nil;
}

void applyBorderToLayer(CALayer<DRCALayerStorageProtocol> *layer,
                        const diamond::engine::RenderLayer &renderLayer,
                        const DRCARenderLayerHostPlan &hostPlan)
{
  // Some layers like Text, will have a different drawing method to apply a stroke.
  if (hostPlan.defersBorderDrawing()) {
    return;
  }

  auto stroke = renderLayer.stroke;

  // If the layer doesn't support advanced borders, just fallback to a simple one.
  if (!hostPlan.supportsAdvancedBorder()) {
    if (stroke) {
      setBorderColor(layer, stroke->strokeColor.getFirstColor());
      layer.borderWidth = diamond::toCGFloat(stroke->strokeWidth);
    } else {
      setBorderColor(layer, nil);
      layer.borderWidth = 0;
    }
    return;
  }

  bool borderShouldBeOnMainLayer = NO;

  const bool needsBorder = stroke.has_value();
  if (needsBorder) {
    // Figure out where we can put the border, either on the main layer or in a border layer.
    const bool mainLayerIsShapeLayer = [layer isKindOfClass:[DRCAShapeLayer class]];

    // Check if the shape layer has a gradient fill - if so, we need a separate border layer
    // because the gradient sublayer would cover the stroke if drawn on the main layer.
    bool hasGradientFill = NO;
    if (mainLayerIsShapeLayer) {
      DRCAShapeLayer *shapeLayer = DESafeCastToClass(layer, DRCAShapeLayer);
      hasGradientFill = (shapeLayer.dr_gradientLayer != nil);
    }

    // When the border is centered, we can just use the main layer's shape to render it.
    // Exception: if there's a gradient fill, we need a separate border layer.
    borderShouldBeOnMainLayer = mainLayerIsShapeLayer &&
      (!stroke || stroke->borderPosition == diamond::engine::BorderPosition::Center) && !hasGradientFill;

    // Determine the layer to use for the border.
    DRCAShapeLayer *const mainShapeLayer = mainLayerIsShapeLayer ? DESafeCastToClass(layer, DRCAShapeLayer) : nil;
    DRCAShapeLayer *borderLayer = borderShouldBeOnMainLayer ? mainShapeLayer : layer.dr_borderLayer;

    // Create a border layer child, if necessary.
    if (!borderLayer && !borderShouldBeOnMainLayer) {
      borderLayer = createBorderLayer();
      setFillColor(borderLayer, [DRColor clearColor].CGColor); // Only show the border.
      [layer addSublayer:borderLayer];
      layer.dr_borderLayer = borderLayer;
    }

    CGFloat strokeWidth = stroke ? diamond::toCGFloat(stroke->strokeWidth) : 0;

    const diamond::LineCap lineCap = stroke->lineCap;
    diamond::LineJoin lineJoin = stroke->lineJoin;

    // If not a shape layer, then we need to figure out the shape to use for the border.
    if (renderLayer.type != diamond::engine::RenderLayerType::SHAPE) {
      // Determine potential size adjustment and tweak to radius based on border position.
      CGFloat adjustment = 0;
      const CGRect rect = layer.bounds;
      if (stroke) {
        const CGFloat strokeHalfWidth = strokeWidth / 2;
        switch (renderLayer.stroke->borderPosition) {
          case diamond::engine::BorderPosition::Center:
          default:
            // No changes needed.
            break;

          case diamond::engine::BorderPosition::Inside: {
            adjustment = strokeHalfWidth;
            // For Inside border always force to butt and miter for lineCap and lineJoin
            lineJoin = diamond::LineJoin::Miter;

            // When we have a border on the inside, stops
            const CGFloat maxAdjustment = std::min(rect.size.width, rect.size.height) / 4;
            if (adjustment > maxAdjustment) {
              adjustment = maxAdjustment;
              strokeWidth = adjustment * 2;
            }
            break;
          }

          case diamond::engine::BorderPosition::Outside:
            adjustment = -strokeHalfWidth;
            break;
        }
      }

      // Figure out if we need an updated path for this layer.
      CGPathRef updatedPath = [DRCALayerShapeGeometry updatedPathForLayer:borderLayer
                                                              renderLayer:renderLayer
                                                                     rect:rect
                                                                   radius:renderLayer.cornerRadius
                                                               adjustment:adjustment
                                                            minimumRadius:CGFLOAT_MIN];
      if (updatedPath) {
        borderLayer.path = updatedPath;
        CGPathRelease(updatedPath);
      }
    } else if (!borderShouldBeOnMainLayer) {
      // For SHAPE layers with a separate border layer (e.g., when there's a gradient fill),
      // copy the path from the main shape layer.
      DRCAShapeLayer *mainLayer = DESafeCastToClass(layer, DRCAShapeLayer);
      if (mainLayer) {
        borderLayer.path = mainLayer.path;
      }
    }

    // Update border properties - use gradient stroke if needed
    configureGradientStrokeForShapeLayer(borderLayer,
                                         stroke->strokeColor,
                                         strokeWidth,
                                         lineCap,
                                         lineJoin,
                                         diamond::toCGFloat(stroke->strokeStart),
                                         diamond::toCGFloat(stroke->strokeEnd),
                                         layer.bounds.size,
                                         stroke->borderPosition);
  }

  // Remove sublayer used for border, if no border or border handled by main layer.
  if (layer.dr_borderLayer && (!needsBorder || borderShouldBeOnMainLayer)) {
    // Also clear stroke gradient on border layer before removing it
    clearStrokeGradientLayer(layer.dr_borderLayer);

    clearBorder(layer);
  }

  // Clear border on main shape, no border or border handled by sublayer.
  if (borderShouldBeOnMainLayer != layer.dr_borderIsDirectlyOnLayer) {
    if (!borderShouldBeOnMainLayer && (!needsBorder || layer.dr_borderLayer != nil)) {
      DRCAShapeLayer *mainShapeLayer = DESafeCastToClass(layer, DRCAShapeLayer);
      // Clear stroke gradient if present on main layer
      clearStrokeGradientLayer(mainShapeLayer);

      setStrokeColor(mainShapeLayer, [DRColor clearColor].CGColor);
      mainShapeLayer.strokeStart = 0.0;
      mainShapeLayer.strokeEnd = 1.0;
      mainShapeLayer.lineWidth = 0.0;
      mainShapeLayer.lineCap = kCALineCapButt;
      mainShapeLayer.lineJoin = kCALineJoinMiter;
    }
    layer.dr_borderIsDirectlyOnLayer = borderShouldBeOnMainLayer;
  }
}

void applyBlendModeToLayer(CALayer<DRCALayerStorageProtocol> *layer, const diamond::engine::RenderLayer &renderLayer)
{
  const diamond::BlendMode blendMode = renderLayer.blendMode;
  NSString *const filterName = toCABlendModeFilterName(blendMode);
  layer.compositingFilter = filterName;
}

void clearBlendMode(CALayer<DRCALayerStorageProtocol> *layer)
{
  layer.compositingFilter = nil;
}

void applyEffectsToLayerContents(CALayer<DRCALayerStorageProtocol> *layer,
                                 const diamond::engine::RenderLayer &renderLayer,
                                 id<DRMediaManager> _Nullable mediaManager,
                                 DRResourceRequestBlock _Nullable resourceRequestBlock,
                                 DRResourceReadyBlock _Nullable resourceReadyBlock)
{
  const std::optional<diamond::LayerEffects> &contentLayerEffects = renderLayer.contentLayerEffects;
  if (!contentLayerEffects.has_value() || contentLayerEffects.value().isEmpty()) {
    layer.filters = nil;
    return;
  }

  NSArray *const contentLayerEffectFilters =
    toLayerEffectFilters(contentLayerEffects.value(), mediaManager, resourceRequestBlock, resourceReadyBlock);
  layer.filters = contentLayerEffectFilters;
}

void clearContentLayerEffects(CALayer<DRCALayerStorageProtocol> *layer)
{
  layer.filters = nil;
}

void clearShadow(CALayer<DRCALayerStorageProtocol> *layer)
{
  layer.shadowOpacity = 0;
  layer.shadowPath = nil;
}

// layer is what we are applying the shadow too - if we have a shapeLayer passed in we will try to use the layers path for performance
// If we any children and no shape layer we fall back to the slow path for accuracy
// TODO: There is a bug somewhere here with scaling layers
void applyShadowToLayer(CALayer<DRCALayerStorageProtocol> *layer,
                        BOOL hasChildren,
                        const diamond::engine::RenderLayer &renderLayer)
{
  using namespace diamond::engine;
  if (renderLayer.shadow.has_value()) {
    // Setup shadow properties
    const ShadowSettings shadow = *renderLayer.shadow;
    setShadowColor(layer, shadow.color.getFirstColor());
    layer.shadowOffset = diamond::toCGSize(shadow.offset);
    layer.shadowOpacity = diamond::toFloat(shadow.opacity);
    layer.shadowRadius = diamond::toFloat(shadow.radius);

    // Figure out how to specify the shadow path.
    DRCAShapeLayer *const shapeLayer = shapeLayerForShadow(layer);
    if (shapeLayer) {
      // If we have a shapeLayer, then we can use the path for the shadowPath!
      layer.shadowPath = shapeLayer.path;
    } else if (hasChildren || renderLayer.type == diamond::engine::RenderLayerType::TEXT) {
      // For now we fallback to the slow shadow path for layers with multiple children so
      // we get the behavior of the shadow being applied to each layer. In the future we could
      // be smarter about this to try and use the fast shadowPath as often as possible
      layer.shadowPath = nil;
    } else {
      // Compute the shadow with the corner radius
      CGPathRef path = [DRCALayerShapeGeometry updatedPathForLayer:layer
                                                       renderLayer:renderLayer
                                                              rect:layer.bounds
                                                            radius:renderLayer.cornerRadius
                                                        adjustment:0
                                                     minimumRadius:CGFLOAT_MIN];
      if (path) {
        layer.shadowPath = path;
        CGPathRelease(path);
      }
    }
  } else {
    clearShadow(layer);
  }
}

NS_ASSUME_NONNULL_END
