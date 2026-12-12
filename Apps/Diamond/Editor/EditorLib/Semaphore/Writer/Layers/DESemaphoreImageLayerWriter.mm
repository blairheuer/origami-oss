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

#import "DESemaphoreImageLayerWriter.h"

#import <EditorLib/DESemaphoreConstants.h>
#import <EditorLib/DESemaphoreEnums.h>
#import <EditorLib/DESemaphoreLayerWriter+Private.h>
#import <EditorLib/DESemaphoreWriterState.h>
#import <Model/DECommonPatches.h>
#import <Model/DECommonPorts.h>
#import <Model/DEComposition.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEValue.h>
#import <diamond/foundation/render_layer.h>
#import <diamond/foundation/render_state.h>

@interface DESemaphoreImageLayerWriter ()

// An image is "glyph like" if it has one color layer masked to it. In order to have this
// communicated correctly via semaphore, we have to specify glyph metadata for it instead
// of actually masking the color layer to it (since the image becomes a fill on a rectangle
// so the color would mask the entire rectangle).
@property (nonatomic, readonly) BOOL isGlyphLike;

// Semaphore image index for the associated image. Unique per image identifier. Returns
// NSNotFound if no image specified on layer.
@property (nonatomic, readonly) NSInteger imageIndex;

@end

@implementation DESemaphoreImageLayerWriter

+ (NSArray<NSString *> *)supportedPrototypes
{
  return @[
    DEPatchPrototypeImageLayer,
    DEPatchPrototypeVideoLayer,
    // Some really old layers have this prototype apparently.
    @"builtin.image",
  ];
}

- (NSString *)semaphoreLayerType
{
  return kDESemaphoreLayerTypeRectangle;
}

- (NSInteger)imageIndex
{
  NSInteger imageIndex = NSNotFound;

  diamond::engine::ID imageID = self.renderLayer.contents;
  if (imageID != diamond::engine::IDInvalid) {
    imageIndex = [self.state imageIndexForImageIdentifier:imageID];
  }

  return imageIndex;
}

- (NSDictionary *)semaphoreFill
{
  NSDictionary *fill = nil;

  NSInteger imageIndex = self.imageIndex;
  if (imageIndex != NSNotFound) {
    const auto contentMode =
      (diamond::engine::ContentMode)[[self valueForPortWithTag:DELayerPortTag::ContentMode] integerValue];
    fill = @{
      kDESemaphoreKeyFillType : kDESemaphoreFillTypeImage,
      kDESemaphoreKeyFillBehavior : deSemaphoreFillContentModeWrite(contentMode),
      kDESemaphoreKeyImage : @(imageIndex),
    };
  }

  return fill;
}

- (NSDictionary *)customAttributes
{
  NSDictionary *result = nil;

  if (self.isGlyphLike) {
    // Access raw maskedLayers here.
    const auto &maskedLayers = self.hierarchy->maskedLayers;
    const auto &maskedRenderLayer = self.state.renderState.getLayerMustCheckIfValid(maskedLayers.front().layerPath);
    if (maskedRenderLayer.isValid()) {
      result = @{
        kDESemaphoreKeyMetadata : @ {
          kDESemaphoreKeyGlyph : @ {
            kDESemaphoreKeyFill : @ {
              kDESemaphoreKeyType : kDESemaphoreFillTypeColor,
              kDESemaphoreKeyColor : deSemaphoreWriterColor(maskedRenderLayer.backgroundColor.getFirstColor()),
            },
            kDESemaphoreKeyType : kDESemaphoreKeyGlyph,
            kDESemaphoreKeyImage : @(self.imageIndex),
          },
        },
      };
    }
  }

  return result;
}

- (BOOL)isGlyphLike
{
  // Determines whether this layer should be treated like a glyph. Which means that it is an image
  // layer with only a color fill masked to it.

  // Must have an image set.
  if (self.imageIndex == NSNotFound) {
    return NO;
  }

  // Access raw maskedLayers here.
  const auto &maskedLayers = self.hierarchy->maskedLayers;

  // Must have exactly one masked layer.
  if (maskedLayers.size() != 1) {
    return NO;
  }

  // That masked layer must be a color fill.
  const auto &maskedRenderLayer = self.state.renderState.getLayerMustCheckIfValid(maskedLayers.front().layerPath);
  return maskedRenderLayer.isValid() && (maskedRenderLayer.type == diamond::engine::RenderLayerType::COLOR_FILL);
}

- (const std::vector<RenderLayerHierarchy> &)maskedLayers
{
  // When we want to try this image as a glyph, we will handle the masked color layer ourselves
  // and thus should return an empty vector to everyone else.
  static std::vector<RenderLayerHierarchy> emptyMaskedLayers;
  if (self.isGlyphLike) {
    return emptyMaskedLayers;
  }

  return super.maskedLayers;
}

@end
