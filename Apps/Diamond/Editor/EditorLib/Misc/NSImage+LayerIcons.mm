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

#import "NSImage+LayerIcons.h"

#import <Common/DPlatforms.h>
#import <DEReportObjC/DEReportObjC.h>
#import <DesktopUIUtils/NSImage+Color.h>
#import <DesktopUIUtils/NSImage+DecodedImage.h>
#import <Log/DLog.h>
#import <Model/DECommonPatches.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchEditorDataLibraryInfo.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Classifications.h>
#import <OrigamiStyles/NSColor+DEColors.h>

#import "DELayerIconDescriptor.h"
#import "DESystemLookup.h"

@implementation NSImage (LayerIcons)

NS_INLINE NSString *previewContextAsString(DEPreviewContext context)
{
  switch (context) {
    case DEPreviewContextLayer:
      return @"DEPreviewContextLayer";
    case DEPreviewContextLayerSelected:
      return @"DEPreviewContextLayerSelected";
    case DEPreviewContextPatch:
      return @"DEPreviewContextPatch";
    case DEPreviewContextInsertLayer:
      return @"DEPreviewContextInsertLayer";
    case DEPreviewContextInsertLayerSelected:
      return @"DEPreviewContextInsertLayerSelected";
    case DEPreviewContextRecentLayer:
      return @"DEPreviewContextRecentLayer";
    case DEPreviewContextRecentLayerSelected:
      return @"DEPreviewContextRecentLayerSelected";
    case DEPreviewContextMenuItem:
      return @"DEPreviewContextMenuItem";
    case DEPreviewHeaderDevice:
      return @"DEPreviewHeaderDevice";
    case DEPreviewContextInsertLocalComponent:
      return @"DEPreviewContextInsertLocalComponent";
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(DEPreviewContext, context);
  }
}

+ (NSCache *)layerIconCache
{
  static NSCache *layerIconCache;
  if (!layerIconCache) {
    layerIconCache = [NSCache new];
  }
  return layerIconCache;
}

+ (NSString *)layerIconCacheName:(NSString *)name previewContext:(DEPreviewContext)context
{
  return [name stringByAppendingFormat:@"-%@", previewContextAsString(context)];
}

+ (NSImage *)de_layerIconFromBundleWithName:(NSString *)name
{
  static NSBundle *layerIconBundle;
  if (!layerIconBundle) {
    // We need a class that's part of EditorLib so [NSBundle mainBundle] won't work here and this class'
    // bundle is part of AppKit as it's a category
    NSString *bundlePath = [[NSBundle bundleForClass:[DERoot class]] pathForResource:@"LayerIcons"
                                                                              ofType:nil
                                                                         inDirectory:nil];
    layerIconBundle = [NSBundle bundleWithPath:bundlePath];
  }
  NSImage *const found = [layerIconBundle imageForResource:name];
  if (found) {
    return found;
  }

  // Log the image name we couldn't find
  NSString *const msg = [NSString stringWithFormat:@"Failed to find image %@ in LayerIcons", name];
  DEReportMustFix(@"%@", msg);
  // If we didn't find any image we should log and also return an non-null error image
  // This will help people using the app to identify any missing assets and allows us
  // to skip null checks for APIs that expect nonnull images (finding in the bundle could return nil)
  static NSImage *errorImage = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    errorImage = [NSImage de_placeholderImageWithSize: {16, 16} scale:2.];
  });

  return errorImage;
}

+ (NSImage *)de_layerIconFromSFSymbolWithName:(NSString *)name
{
  NSImage *symbol = [NSImage imageWithSystemSymbolName:name accessibilityDescription:name];
  if (!symbol) {
    DEReportMustFix(@"Failed to find SF Symbol %@", name);
    static NSImage *errorImage = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
      errorImage = [NSImage de_placeholderImageWithSize: {16, 16} scale:2.];
    });
    return errorImage;
  }

  // Configure at a large point size to get a detailed glyph for rasterization.
  NSImageSymbolConfiguration *config = [NSImageSymbolConfiguration configurationWithPointSize:96.
                                                                                       weight:NSFontWeightMedium
                                                                                        scale:NSImageSymbolScaleMedium];
  symbol = [symbol imageWithSymbolConfiguration:config];

  // Rasterize into a high-resolution bitmap at a normalized logical size.
  //
  // Why rasterize:
  // 1. SF Symbols are template images by default. DETintedImage's tinting
  //    (NSCompositingOperationSourceAtop after [super draw]) doesn't interact
  //    correctly with AppKit's template rendering path, causing the icon to
  //    stay black regardless of context (selection state, dark mode).
  // 2. Different SF Symbols have different natural sizes at the same point size
  //    (e.g. "perspective" is much wider than "folder"). Drawing into a fixed
  //    target rect normalizes them all to a consistent icon size.
  // 3. We use a 4x scale factor (64x64 pixels for 16pt logical) so the icon
  //    stays crisp when the patch graph is magnified via NSScrollView.
  const CGFloat targetSize = 16.;
  const CGFloat scaleFactor = 4.;
  const NSInteger pixelDimension = (NSInteger)(targetSize * scaleFactor);

  NSBitmapImageRep *rep = [[NSBitmapImageRep alloc] initWithBitmapDataPlanes:NULL
                                                                  pixelsWide:pixelDimension
                                                                  pixelsHigh:pixelDimension
                                                               bitsPerSample:8
                                                             samplesPerPixel:4
                                                                    hasAlpha:YES
                                                                    isPlanar:NO
                                                              colorSpaceName:NSCalibratedRGBColorSpace
                                                                 bytesPerRow:0
                                                                bitsPerPixel:0];
  rep.size = NSMakeSize(targetSize, targetSize);

  NSGraphicsContext *ctx = [NSGraphicsContext graphicsContextWithBitmapImageRep:rep];
  [NSGraphicsContext saveGraphicsState];
  [NSGraphicsContext setCurrentContext:ctx];

  // Draw the symbol as black (non-template) into the bitmap, fitted and centered.
  [symbol setTemplate:NO];
  NSSize symbolSize = symbol.size;
  CGFloat fitScale = std::min(targetSize / symbolSize.width, targetSize / symbolSize.height);
  CGFloat drawWidth = symbolSize.width * fitScale;
  CGFloat drawHeight = symbolSize.height * fitScale;
  CGFloat drawX = (targetSize - drawWidth) / 2.;
  CGFloat drawY = (targetSize - drawHeight) / 2.;

  [symbol drawInRect:NSMakeRect(drawX, drawY, drawWidth, drawHeight)
            fromRect:NSZeroRect
           operation:NSCompositingOperationSourceOver
            fraction:1.0];

  [NSGraphicsContext restoreGraphicsState];

  NSImage *result = [[NSImage alloc] initWithSize:NSMakeSize(targetSize, targetSize)];
  [result addRepresentation:rep];
  return result;
}

+ (NSImage *)de_cachedLayerIconNamed:(NSString *)name
                      previewContext:(DEPreviewContext)context
                        isFromSystem:(BOOL)isFromSystem
{
  auto __weak weakSelf = self;
  return [self de_cachedLayerIconNamed:name
                        previewContext:context
                          isFromSystem:isFromSystem
                     defaultImageBlock:^NSImage * {
                       return [weakSelf de_layerIconFromBundleWithName:name];
                     }];
}

+ (NSImage *)de_cachedLayerIconNamed:(NSString *)name
                      previewContext:(DEPreviewContext)context
                        isFromSystem:(BOOL)isFromSystem
                   defaultImageBlock:(NSImage * (^)(void))defaultImageBlock
{
  NSString *cacheName = [self layerIconCacheName:name previewContext:context];
  NSImage *image = [self.layerIconCache objectForKey:cacheName];
  if (!image) {
    image = defaultImageBlock();

    // Tint the image based on the context
    image = [self tintImage:image previewContext:context isFromSystem:isFromSystem];

    // Cache the tinted version for performance
    if (image) {
      [self.layerIconCache setObject:image forKey:cacheName];
    }
  }

  return image;
}

+ (NSImage *)tintImage:(NSImage *)image previewContext:(DEPreviewContext)context isFromSystem:(BOOL)isFromSystem
{
  NSColor *tintColor = nil;
  switch (context) {
    case DEPreviewContextInsertLayer:
      tintColor = [NSColor fbeInsertLayerIconPreviewTintColor];
      break;
    case DEPreviewContextLayer:
      if (isFromSystem) {
        tintColor = [NSColor fbeExternalSystemPatchIconPreviewTintColor];
      } else {
        tintColor = [NSColor fbeSidebarIconPreviewTintColor];
      }
      break;
    case DEPreviewContextLayerSelected:
      tintColor = [NSColor fbeSidebarSelectionIconColor];
      break;
    case DEPreviewContextInsertLocalComponent:
      tintColor = [NSColor fbeLocalComponentIconColor];
      break;
    case DEPreviewContextPatch:
      tintColor = [NSColor fbePatchIconPreviewTintColor];
      break;
    case DEPreviewContextInsertLayerSelected:
      tintColor = [NSColor fbeSidebarSelectionIconColor];
      break;
    case DEPreviewContextRecentLayerSelected:
      tintColor = [NSColor fbeAccentColor];
      break;
    case DEPreviewContextRecentLayer:
    case DEPreviewHeaderDevice:
      tintColor = [NSColor blackColor];
      break;
    case DEPreviewContextMenuItem:
      tintColor = [NSColor fbeMenuIconTintColor];
      break;
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT(DEPreviewContext, context);
      break;
  }
  return [image tintWithColor:tintColor];
}

+ (NSImage *)de_imageForPatchInstance:(DEPatchInstance *)patch
                         systemLookup:(DESystemLookup *)systemLookup
                            inContext:(DEPreviewContext)context
                                scale:(CGFloat)scale
{
  return [self de_imageForPrototype:patch.prototype
                           platform:patch.editorData.libraryInfo.platform
                             system:patch.editorData.libraryInfo.system
                               type:patch.type
                       systemLookup:systemLookup
                          inContext:context
                              scale:scale];
}

+ (NSImage *)de_imageForPatchContainer:(DEPatchContainer *)patch
                          systemLookup:(DESystemLookup *)systemLookup
                             inContext:(DEPreviewContext)context
                                 scale:(CGFloat)scale
{
  return [self de_imageForPrototype:patch.prototype
                           platform:patch.editorData.libraryInfo.platform
                             system:patch.editorData.libraryInfo.system
                               type:patch.type
                       systemLookup:systemLookup
                          inContext:context
                              scale:scale];
}

+ (NSImage *)de_imageForPrototype:(NSString *)prototype
                         platform:(NSString *)platform
                           system:(NSString *)system
                             type:(DEPatchType)type
                     systemLookup:(DESystemLookup *)systemLookup
                        inContext:(DEPreviewContext)context
                            scale:(CGFloat)scale
{
  static NSDictionary<NSString *, DELayerIconDescriptor *> *iconDescriptorsByPrototypeInPatchContext;
  static NSDictionary<NSString *, DELayerIconDescriptor *> *iconDescriptorsByPrototypeInLayerContext;

  BOOL useLargePreview =
    !(context == DEPreviewContextMenuItem || context == DEPreviewContextInsertLayer ||
      context == DEPreviewContextInsertLayerSelected || context == DEPreviewContextInsertLocalComponent) &&
    (context == DEPreviewContextPatch);

  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    iconDescriptorsByPrototypeInLayerContext = @ {
      DEPatchPrototypeColorFill : [DELayerIconDescriptor bundleImage:@"icon_color"],
      DEPatchPrototypeGradientFill : [DELayerIconDescriptor bundleImage:@"icon_gradient"],
      DEPatchPrototypeImageLayer : [DELayerIconDescriptor bundleImage:@"icon_image"],
      DEPatchPrototypeVideoLayer : [DELayerIconDescriptor bundleImage:@"icon_video"],
      DEPatchPrototypeHLSLayer : [DELayerIconDescriptor bundleImage:@"icon_video"],
      DEPatchPrototypeKeyframes1Layer : [DELayerIconDescriptor bundleImage:@"icon_video"],
      DEPatchPrototypeKeyframesLayer : [DELayerIconDescriptor bundleImage:@"icon_video"],
      DEPatchPrototypeLottieLayer : [DELayerIconDescriptor bundleImage:@"icon_lottie"],
      DEPatchPrototypeLayerGroup : [DELayerIconDescriptor bundleImage:@"icon_group"],
      DEPatchPrototypeYogaGroup : [DELayerIconDescriptor bundleImage:@"icon_group"],
      DEPatchPrototypeShapeLayer : [DELayerIconDescriptor bundleImage:@"icon_shape"],
      DEPatchPrototypeRectangleLayer : [DELayerIconDescriptor bundleImage:@"icon_rectangle"],
      DEPatchPrototypeProgressRing : [DELayerIconDescriptor bundleImage:@"icon_progressring"],
      DEPatchPrototypeTextLayer : [DELayerIconDescriptor bundleImage:@"icon_text"],
      DEPatchPrototypeCircle : [DELayerIconDescriptor bundleImage:@"icon_circle"],
      DEPatchPrototypeEllipse : [DELayerIconDescriptor bundleImage:@"icon_circle"],
      DEPatchPrototypeParticleLayer : [DELayerIconDescriptor bundleImage:@"icon_particle"],
      DEPatchPrototypeHitArea : [DELayerIconDescriptor bundleImage:@"icon_hitarea"],
      DEPatchPrototypeViewfinderLayer : [DELayerIconDescriptor bundleImage:@"icon_viewfinder"],
      DEPatchPrototypeStaticMapLayer : [DELayerIconDescriptor bundleImage:@"icon_map"],
      DEPatchPrototypeMapViewLayer : [DELayerIconDescriptor bundleImage:@"icon_map"],
      DEPatchPrototypeSublayerContainer : [DELayerIconDescriptor bundleImage:@"icon_container"],
      DEPatchPrototypePerspectiveGroup : [DELayerIconDescriptor sfSymbol:@"square.stack"],
      DEPatchPrototypeView3DLayer : [DELayerIconDescriptor sfSymbol:@"view.3d"],
      DEPatchPrototypeModel3DLayer : [DELayerIconDescriptor sfSymbol:@"cube"],
      DEPatchPrototypeGroup3DLayer : [DELayerIconDescriptor sfSymbol:@"move.3d"],
      DEPatchPrototypeShaderLayer : [DELayerIconDescriptor sfSymbol:@"app.background.dotted"],
      DEPatchPrototypeCloneLayer : [DELayerIconDescriptor sfSymbol:@"rectangle.on.rectangle.dashed"],
      DEPatchPrototypeReflectiveContainer : [DELayerIconDescriptor bundleImage:@"icon_container"],
    };
    iconDescriptorsByPrototypeInPatchContext = @ {
      DEPatchPrototypeColorFill : [DELayerIconDescriptor bundleImage:@"icon_color"],
      DEPatchPrototypeGradientFill : [DELayerIconDescriptor bundleImage:@"icon_gradient"],
      DEPatchPrototypeImageLayer : [DELayerIconDescriptor bundleImage:@"icon_image"],
      DEPatchPrototypeVideoLayer : [DELayerIconDescriptor bundleImage:@"icon_video"],
      DEPatchPrototypeHLSLayer : [DELayerIconDescriptor bundleImage:@"icon_video"],
      DEPatchPrototypeKeyframes1Layer : [DELayerIconDescriptor bundleImage:@"icon_video"],
      DEPatchPrototypeKeyframesLayer : [DELayerIconDescriptor bundleImage:@"icon_video"],
      DEPatchPrototypeLottieLayer : [DELayerIconDescriptor bundleImage:@"icon_lottie"],
      DEPatchPrototypeLayerGroup : [DELayerIconDescriptor bundleImage:@"icon_group"],
      DEPatchPrototypeYogaGroup : [DELayerIconDescriptor bundleImage:@"icon_group"],
      DEPatchPrototypeShapeLayer : [DELayerIconDescriptor bundleImage:@"icon_shape"],
      DEPatchPrototypeRectangleLayer : [DELayerIconDescriptor bundleImage:@"icon_rectangle"],
      DEPatchPrototypeProgressRing : [DELayerIconDescriptor bundleImage:@"icon_progressring"],
      DEPatchPrototypeTextLayer : [DELayerIconDescriptor bundleImage:@"icon_text"],
      DEPatchPrototypeCircle : [DELayerIconDescriptor bundleImage:@"icon_circle"],
      DEPatchPrototypeEllipse : [DELayerIconDescriptor bundleImage:@"icon_circle"],
      DEPatchPrototypeParticleLayer : [DELayerIconDescriptor bundleImage:@"icon_particle"],
      DEPatchPrototypeHitArea : [DELayerIconDescriptor bundleImage:@"icon_hitarea"],
      DEPatchPrototypeViewfinderLayer : [DELayerIconDescriptor bundleImage:@"icon_viewfinder"],
      DEPatchPrototypeStaticMapLayer : [DELayerIconDescriptor bundleImage:@"icon_map"],
      DEPatchPrototypeMapViewLayer : [DELayerIconDescriptor bundleImage:@"icon_map"],
      DEPatchPrototypeSublayerContainer : [DELayerIconDescriptor bundleImage:@"icon_container"],
      DEPatchPrototypePerspectiveGroup : [DELayerIconDescriptor sfSymbol:@"square.stack"],
      DEPatchPrototypeView3DLayer : [DELayerIconDescriptor sfSymbol:@"view.3d"],
      DEPatchPrototypeModel3DLayer : [DELayerIconDescriptor sfSymbol:@"cube"],
      DEPatchPrototypeGroup3DLayer : [DELayerIconDescriptor sfSymbol:@"move.3d"],
      DEPatchPrototypeShaderLayer : [DELayerIconDescriptor sfSymbol:@"app.background.dotted"],
      DEPatchPrototypeCloneLayer : [DELayerIconDescriptor sfSymbol:@"rectangle.on.rectangle.dashed"],
      DEPatchPrototypeReflectiveContainer : [DELayerIconDescriptor bundleImage:@"icon_container"],
    };
  });

  NSDictionary<NSString *, DELayerIconDescriptor *> *iconDescriptorsByPrototype;
  if (context == DEPreviewContextPatch || context == DEPreviewContextMenuItem) {
    iconDescriptorsByPrototype = iconDescriptorsByPrototypeInPatchContext;
  } else if (context == DEPreviewContextLayer || context == DEPreviewContextLayerSelected ||
             context == DEPreviewContextInsertLayer || context == DEPreviewContextInsertLayerSelected ||
             context == DEPreviewContextRecentLayer || context == DEPreviewContextRecentLayerSelected) {
    iconDescriptorsByPrototype = iconDescriptorsByPrototypeInLayerContext;
  }

  // Check if this system has a custom icon
  NSImage *image = [systemLookup systemIconForPrototype:prototype scale:scale useLargePreview:useLargePreview];
  if (image) {
    // Make sure our cache name is different for large icons
    NSString *cacheName = prototype;
    return [self de_cachedLayerIconNamed:cacheName
                          previewContext:context
                            isFromSystem:YES
                       defaultImageBlock:^NSImage * {
                         return image;
                       }];
  }

  DELayerIconDescriptor *iconDescriptor = iconDescriptorsByPrototype[prototype];

  // Systems are the most important
  if (!iconDescriptor && system) {
    if ([system isEqualToString:DRSystemFDS]) {
      iconDescriptor = [DELayerIconDescriptor bundleImage:@"icon_fds"];
    } else if ([system isEqualToString:DRSystemMaterial]) {
      iconDescriptor = [DELayerIconDescriptor bundleImage:@"icon_android"];
    }
  }

  // Fallback to platforms
  if (!iconDescriptor && platform) {
    if ([platform isEqualToString:DRPlatformAndroid]) {
      iconDescriptor = [DELayerIconDescriptor bundleImage:@"icon_android"];
    } else if ([platform isEqualToString:DRPlatformiOS]) {
      iconDescriptor = [DELayerIconDescriptor bundleImage:@"icon_ios"];
    }
  }

  // Fallback to inspecting the prototype (legacy)
  if (!iconDescriptor && prototype) {
    if ([prototype hasPrefix:DEPatchPrototypeFDSPrefix]) {
      iconDescriptor = [DELayerIconDescriptor bundleImage:@"icon_fds"];
      DEReportWarning(@"Need to add FIG system tag to: %@", prototype);
    } else if ([prototype hasPrefix:DEPatchPrototypeiOSPrefix]) {
      // Some desginer named this icon IOS instead of iOS so don't break case-sensitive fs
      iconDescriptor = [DELayerIconDescriptor bundleImage:@"icon_ios"];
      DEReportWarning(@"Need to add iOS platform tag to: %@", prototype);
    } else if ([prototype hasPrefix:DEPatchPrototypeMaterialPrefix]) {
      iconDescriptor = [DELayerIconDescriptor bundleImage:@"icon_android"];
      DEReportWarning(@"Need to add Android platform tag to: %@", prototype);
    } else if (DEPatchPrototypeIsVirtualSublayer(prototype)) {
      iconDescriptor = [DELayerIconDescriptor bundleImage:@"icon_virtual_container"];
    }
  }

  if (!iconDescriptor) {
    iconDescriptor = [DELayerIconDescriptor bundleImage:@"icon_component"];
  }

  NSString *cacheName = iconDescriptor.name;
  if (iconDescriptor.type == DELayerIconTypeSFSymbol) {
    cacheName = [@"sf:" stringByAppendingString:iconDescriptor.name];
  }

  auto __weak weakSelf = self;
  return [self de_cachedLayerIconNamed:cacheName
                        previewContext:context
                          isFromSystem:NO
                     defaultImageBlock:^NSImage * {
                       if (iconDescriptor.type == DELayerIconTypeSFSymbol) {
                         return [weakSelf de_layerIconFromSFSymbolWithName:iconDescriptor.name];
                       }
                       return [weakSelf de_layerIconFromBundleWithName:iconDescriptor.name];
                     }];
}

+ (NSImage *)de_blankLayerPreviewIconInContext:(DEPreviewContext)context
{
  return [self de_cachedLayerIconNamed:@"Blank" previewContext:context isFromSystem:NO];
}

@end
