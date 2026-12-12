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

#import "DEDebugRenderLayerCommand.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Renderer/DRCALayer.h>
#import <Renderer/DRRenderLayerInfo.h>
#import <Renderer/DRRenderer.h>
#import <RendererBase/DRGradientLayer.h>

@implementation DEDebugRenderLayerCommand
+ (DDebugCommandDefinition *)commandDefinition
{
  DDebugCommandDefinition *definition = [DDebugCommandDefinition
    definitionWithInvocationCommand:@"render-layer"
                               type:DDebugCommandTypeDocument
                        description:
                          @"Outputs layer information that is being rendered on screen. By default show viewer layers."];

  [definition addArgumentWithType:DDebugArgumentTypeAny
                             name:@"canvas"
                        shortName:@"c"
                         optional:YES
                      description:@"Show selected artboard/component render layers on canvas"];

  [definition addArgumentWithType:DDebugArgumentTypeIdentifier
                             name:@"layer"
                        shortName:@"l"
                         optional:YES
                      description:@"Specify layer"];
  [definition addArgumentWithType:DDebugArgumentTypeAny
                             name:@"info"
                        shortName:@"i"
                         optional:YES
                      description:@"Show layer info"];
  return definition;
}

- (DDebugCommandAction)runWithContext:(id<DDebugExecutionContext>)context output:(id<DDebugConsoleOutput>)output
{
  DRRenderer *renderer = [self renderForViewer];
  if ([context hasValueForArgument:@"canvas"]) {
    renderer = [self activeRenderForCanvas];
  }

  if (!renderer) {
    [output writeError:@"Failed to find renderer"];
    return DDebugCommandActionTerminate;
  }

  DRView *drView = [renderer outputView];
  DRCALayer *rootLayer = drView.layer.sublayers.firstObject;
  if (![rootLayer isKindOfClass:[DRCALayer class]]) {
    [output writeError:@"Failed to find the root layer, this means that this command needs to be updated"];
    return DDebugCommandActionTerminate;
  }

  if ([context hasValueForArgument:@"layer"]) {
    DRCALayer *foundLayer = [self.class findLayer:[context readArgumentAsIdentifier:@"layer"] inLayer:rootLayer];
    if (!foundLayer) {
      [output writeError:@"Failed to find layer"];
      return DDebugCommandActionTerminate;
    }
    rootLayer = foundLayer;
  }

  BOOL showInfo = [context hasValueForArgument:@"info"];
  [self outputLayerInfo:rootLayer indentation:0 output:output showInfo:showInfo];
  return DDebugCommandActionTerminate;
}

- (void)outputLayerInfo:(DRCALayer *)layer
            indentation:(NSInteger)indentationLevel
                 output:(id<DDebugConsoleOutput>)output
               showInfo:(BOOL)showInfo
{
  NSString *indentStr = [@"" stringByPaddingToLength:indentationLevel withString:@" " startingAtIndex:0];

  // Build status indicators
  NSMutableString *statusIndicators = [NSMutableString string];
  if (layer.isHidden) {
    [statusIndicators appendString:@" [HIDDEN]"];
  }

  if ([layer conformsToProtocol:@protocol(DRCALayerStorageProtocol)]) {
    if (layer.dr_renderLayerInfo.isOcclusionCulled) {
      [statusIndicators appendString:@" [CULLED]"];
    }
  } else {
    [statusIndicators appendString:@" [UNKNOWN CULL STATUS]"];
  }

  NSColor *textColor = (statusIndicators.length > 0) ? [NSColor redColor] : [NSColor yellowColor];
  [output writeLine:[NSString stringWithFormat:@"%@id(%@) class(%@)%@",
                                               indentStr,
                                               @([self.class patchIdForLayer:layer]),
                                               layer.className,
                                               statusIndicators]
          withColor:textColor];

  if (showInfo) {
    [output write:[self.class layerInfo:layer indentation:indentationLevel]];
  }

  for (DRCALayer *sublayer in layer.sublayers) {
    [self outputLayerInfo:sublayer indentation:indentationLevel + 1 output:output showInfo:showInfo];
  }
}

+ (DEIdentifier)patchIdForLayer:(DRCALayer *)layer
{
  if ([layer conformsToProtocol:@protocol(DRCALayerStorageProtocol)]) {
    return layer.dr_patchIndexPath.legacyPatchID();
  } else {
    return DEIdentifierInvalid;
  }
}

+ (DRCALayer *)findLayer:(DEIdentifier)layerId inLayer:(DRCALayer *)layer
{
  if ([self patchIdForLayer:layer] == layerId) {
    return layer;
  }

  for (DRCALayer *subLayer in layer.sublayers) {
    DRCALayer *foundLayer = [self findLayer:layerId inLayer:subLayer];
    if (foundLayer) {
      return foundLayer;
    }
  }

  return nil;
}

#pragma mark - printing info

+ (NSString *)layerInfo:(CALayer *)layer indentation:(NSInteger)indentationLevel
{
  NSMutableString *info = [NSMutableString string];
  NSString *strIndent = [@"" stringByPaddingToLength:indentationLevel withString:@" " startingAtIndex:0];
  if (layer.isHidden) {
    [info appendFormat:@"%@HIDDEN", strIndent];
  } else {
    if ([layer isKindOfClass:[DRCALayer class]]) {
      DRCALayer *drcaLayer = (DRCALayer *)layer;
      [info appendFormat:@"%@lastFrameChanged:%@\n", strIndent, @(drcaLayer.dr_lastChangeFrameNumber)];
    }
    [info appendFormat:@"%@frame:(%f, %f, %f, %f)\n",
                       strIndent,
                       layer.frame.origin.x,
                       layer.frame.origin.y,
                       layer.frame.size.width,
                       layer.frame.size.height];
    [info appendFormat:@"%@pos:(%f, %f, %f)\n", strIndent, layer.position.x, layer.position.y, layer.zPosition];
    [info appendFormat:@"%@bounds:(%f, %f, %f, %f)\n",
                       strIndent,
                       layer.bounds.origin.x,
                       layer.bounds.origin.y,
                       layer.bounds.size.width,
                       layer.bounds.size.height];
    [info appendFormat:@"%@background:%@\n", strIndent, [self colorInfo:layer.backgroundColor]];
    [info appendFormat:@"%@opacity:%f\n", strIndent, layer.opacity];
    [info appendFormat:@"%@shadow:%@ offset(%f, %f)\n",
                       strIndent,
                       [self colorInfo:layer.shadowColor],
                       layer.shadowOffset.width,
                       layer.shadowOffset.height];
    if (layer.shadowPath) {
      [info appendFormat:@"%@shadowPath:\n", strIndent];
      [info appendString:[self pathToString:layer.shadowPath indentation:indentationLevel + 2]];
    }
    [info appendFormat:@"%@border:%@ w(%f)\n", strIndent, [self colorInfo:layer.borderColor], layer.borderWidth];

    if ([layer isKindOfClass:[DRGradientLayer class]]) {
      DRGradientLayer *gradientLayer = (DRGradientLayer *)layer;
      [info appendFormat:@"%@gradient:\n", strIndent];
      [info appendString:[self gradientLayerToString:gradientLayer indentation:indentationLevel + 2]];
    }
    [info appendFormat:@"%@maskToBounds:%@\n", strIndent, @(layer.masksToBounds)];
    if (layer.mask) {
      [info appendFormat:@"%@mask:\n", strIndent];
      [info appendString:[self recursiveLayerInfo:layer.mask indentation:indentationLevel + 2]];
    }
  }
  return info;
}

+ (NSString *)recursiveLayerInfo:(CALayer *)layer indentation:(NSInteger)indentationLevel
{
  NSMutableString *info = [NSMutableString string];
  [info appendString:[self layerInfo:layer indentation:indentationLevel]];

  for (CALayer *subLayer in layer.sublayers) {
    [info appendString:[self recursiveLayerInfo:subLayer indentation:indentationLevel + 1]];
  }
  return info;
}

+ (NSString *)gradientLayerToString:(DRGradientLayer *)gradientLayer indentation:(NSInteger)indentationLevel
{
  NSString *strIndent = [@"" stringByPaddingToLength:indentationLevel withString:@" " startingAtIndex:0];
  NSMutableArray *colors = [NSMutableArray array];
  for (int i = 0; i < gradientLayer.colors.count; i++) {
    CGColorRef color = (__bridge CGColorRef)gradientLayer.colors[i];
    [colors addObject:[self colorInfo:color]];
  }

  NSMutableString *description = [NSMutableString string];
  [description appendFormat:@"%@color: %@\n", strIndent, [colors componentsJoinedByString:@" - "]];
  [description appendFormat:@"%@start(%f,%f) - end(%f, %f)\n",
                            strIndent,
                            gradientLayer.startPoint.x,
                            gradientLayer.startPoint.y,
                            gradientLayer.endPoint.x,
                            gradientLayer.endPoint.y];
  [description appendFormat:@"%@type(%hhd)\n", strIndent, gradientLayer.type];
  [description appendFormat:@"%@locations(%@)\n", strIndent, [gradientLayer.locations componentsJoinedByString:@","]];
  return description;
}

+ (NSString *)pathToString:(CGPathRef)cgPath indentation:(NSInteger)indentationLevel
{
  NSString *strIndent = [@"" stringByPaddingToLength:indentationLevel withString:@" " startingAtIndex:0];
  CGRect bounds = CGPathGetPathBoundingBox(cgPath);
  CGRect controlPointBounds = CGPathGetBoundingBox(cgPath);

  NSMutableString *mutableDescription = [NSMutableString string];
  [mutableDescription appendFormat:@"%@Bounds: %@\n", strIndent, NSStringFromRect(bounds)];
  [mutableDescription appendFormat:@"%@Control Point Bounds: %@\n", strIndent, NSStringFromRect(controlPointBounds)];

  NSString *pathStrIndent = [@"" stringByPaddingToLength:indentationLevel + 1 withString:@" " startingAtIndex:0];

  CGPathApplyWithBlock(cgPath, ^(const CGPathElement *element) {
    [mutableDescription appendFormat:@"%@%@\n", pathStrIndent, NSStringFromCGPathElement(element)];
  });

  return mutableDescription;
}

static NSString *NSStringFromCGPathElement(const CGPathElement *element)
{
  NSString *description = nil;
  switch (element->type) {
    case kCGPathElementMoveToPoint: {
      CGPoint point = element->points[0];
      description = [NSString stringWithFormat:@"%f %f %@", point.x, point.y, @"moveto"];
      break;
    }
    case kCGPathElementAddLineToPoint: {
      CGPoint point = element->points[0];
      description = [NSString stringWithFormat:@"%f %f %@", point.x, point.y, @"lineto"];
      break;
    }
    case kCGPathElementAddQuadCurveToPoint: {
      CGPoint point1 = element->points[0];
      CGPoint point2 = element->points[1];
      description =
        [NSString stringWithFormat:@"%f %f %f %f %@", point1.x, point1.y, point2.x, point2.y, @"quadcurveto"];
      break;
    }
    case kCGPathElementAddCurveToPoint: {
      CGPoint point1 = element->points[0];
      CGPoint point2 = element->points[1];
      CGPoint point3 = element->points[2];
      description = [NSString stringWithFormat:@"%f %f %f %f %f %f %@",
                                               point1.x,
                                               point1.y,
                                               point2.x,
                                               point2.y,
                                               point3.x,
                                               point3.y,
                                               @"curveto"];
      break;
    }
    case kCGPathElementCloseSubpath: {
      description = @"closepath";
      break;
    }
    default: {
      DE_SWITCH_UNEXPECTED_VALUE_REPORT(CGPathElementType, element->type);
      description = [NSString stringWithFormat:@"unknown_element_type_%d", element->type];
      break;
    }
  }
  return description;
}

+ (NSString *)colorInfo:(CGColorRef)colorRef
{
  if (!colorRef) {
    return @"none";
  }
  CGFloat alpha = CGColorGetAlpha(colorRef);
  NSColor *color = [NSColor colorWithCGColor:colorRef];
  NSColor *rgbColor = [color colorUsingColorSpace:[NSColorSpace sRGBColorSpace]];
  if (rgbColor) {
    CGFloat r, g, b;
    [rgbColor getRed:&r green:&g blue:&b alpha:NULL];
    return [NSString stringWithFormat:@"rgba(%.2f, %.2f, %.2f, %.2f)", r, g, b, alpha];
  }
  return [NSString stringWithFormat:@"(unknown color)"];
}

@end
