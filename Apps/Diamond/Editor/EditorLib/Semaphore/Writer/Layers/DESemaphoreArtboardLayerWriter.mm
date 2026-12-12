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

#import "DESemaphoreArtboardLayerWriter.h"

#import <optional>

#import <Common/DPlatforms.h>
#import <EditorLib/DESemaphoreLayerWriter+Private.h>
#import <EditorLib/DESemaphoreLayerWriters.h>
#import <EditorLib/DESemaphoreWriter.h>
#import <Model/DECanvasStateModel.h>
#import <Model/DECommonPatches.h>
#import <Model/DECommonPorts.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEValue.h>
#import <Utils/CGGeometry+DAdditions.h>
#import <diamond/utils/math.h>

@interface DESemaphoreArtboardLayerWriter ()
@property (nonatomic, readonly, assign) BOOL exportAsGroup;
@property (nonatomic, readonly, copy) NSString *semaphorePlatform;
@end

@implementation DESemaphoreArtboardLayerWriter {
  std::optional<CGPoint> _computedFrameOrigin;
  std::optional<CGSize> _computedFrameSize;
}

+ (NSArray<NSString *> *)supportedPrototypes
{
  return DEPatchPrototypeScreens();
}

- (BOOL)exportAsGroup
{
  // Export artboards as groups when they are not the root state. This means that it is
  // being displayed within another artboard or state, like the Home state.
  return !self.state.isRootState;
}

- (NSString *)semaphoreLayerType
{
  if (self.exportAsGroup) {
    return [super semaphoreLayerType];
  }
  return kDESemaphoreLayerTypeArtboard;
}

- (BOOL)shouldIncludeSemaphore
{
  if (self.state.canvasState.isComponent) {
    // Use default logic if a component.
  } else if (self.exportAsGroup) {
    // If exported as a group within another artboard, then we only want to include if it
    // is presented. Otherwise, we will be including a lot of extra content that is offscreen.

    DEValue *presented = [self valueForPortWithTag:DEScreenPortTag::DEScreenPortTagOutputPresented
                                  onPatchSelection:self.sourcePatchSelection];
    if (![presented boolValue]) {
      return NO;
    }
  }
  return [super shouldIncludeSemaphore];
}

- (NSString *)semaphoreLayerIdentifier
{
  // Artboards overwrite the identifier to just use the canvas state identifier, so that
  // we can reference this when generating the preview images. Normally layers are also scoped
  // by their canvas state to avoid collisions, but these cannot collide as they are unique.
  return [DESemaphoreWriter identifierForCanvasState:self.state.canvasState];
}

- (NSString *)semaphoreLayerName
{
  // Use the name of the canvasState, if available.
  return self.state.canvasState.name ?: NSLocalizedString(@"Artboard", nil);
}

- (BOOL)canContainSublayers
{
  return YES;
}

- (CGPoint)frameOrigin
{
  if (!_computedFrameOrigin.has_value()) {
    if (self.exportAsGroup) {
      _computedFrameOrigin = [super frameOrigin];
    } else {
      _computedFrameOrigin = CGPointScale([self.state frameOriginForCanvasState], self.scaleFactor);
    }
  }
  return _computedFrameOrigin.value();
}

- (CGSize)frameSize
{
  if (!_computedFrameSize.has_value()) {
    // Find the specified size for the artboard/component. This may include zero for auto/grow sizing.
    CGSize canvasStateFrameSize = CGSizeZero;
    if (self.exportAsGroup) {
      // If being exported as a group, then use standard frame sizing.
      canvasStateFrameSize = [super frameSize];
    } else if (self.state.canvasState.isComponent && !self.state.canvasState.hasSizeOverride) {
      // If a component without a size override, we want to force auto/grow sizing.
      canvasStateFrameSize = CGSizeZero;
    } else {
      // Otherwise, default to custom artboard sizing from canvas.
      canvasStateFrameSize = CGSizeScale([self.state frameSizeForCanvasState], self.scaleFactor);
    }

    // If either dimension is zero, then the sizing is auto or grow and we need to compute it.
    const BOOL widthIsAuto = diamond::math::FloatIsZero(canvasStateFrameSize.width);
    const BOOL heightIsAuto = diamond::math::FloatIsZero(canvasStateFrameSize.height);
    if (widthIsAuto || heightIsAuto) {
      CGSize autoFrameSize = CGSizeZero;
      if (self.state.canvasState.isComponent && self.state.isRootState) {
        // If this is a component, then we have to get the auto/grow size from the child.
        DESemaphoreWriterState *childState = [self.state childStateWithParentSize:self.state.parentSize
                                                                      parentScale:self.scaleFactor
                                                                  parentSemaphore:@{}];
        DESemaphoreLayerWriter *childWriter =
          [DESemaphoreLayerWriters layerWriterForLayerHierarchy:self.sublayers.front() state:childState];
        autoFrameSize = [childWriter frameSize];
      } else {
        // Otherwise, we need to get the auto/grow size from the device.
        autoFrameSize = CGSizeScale(self.state.device.screenSize, self.scaleFactor);
      }

      // Update width if auto/grow.
      if (widthIsAuto) {
        canvasStateFrameSize.width = autoFrameSize.width;
      }
      // Update height if auto/grow.
      if (heightIsAuto) {
        canvasStateFrameSize.height = autoFrameSize.height;
      }
    }
    _computedFrameSize = canvasStateFrameSize;
  }
  return _computedFrameSize.value();
}

- (NSDictionary *)customAttributes
{
  if (self.exportAsGroup) {
    return [super customAttributes];
  }

  return @{
    kDESemaphoreKeyArtboardPlatform : self.semaphorePlatform,
    kDESemaphoreKeyArtboardDensity : @(self.state.device.screenScale),
  };
}

- (NSString *)semaphorePlatform
{
  NSString *origamiPlatform = self.state.device.platform;
  if ([origamiPlatform isEqualToString:DRPlatformiOS]) {
    return kDESemaphoreArtboardPlatformiOS;
  } else if ([origamiPlatform isEqualToString:DRPlatformAndroid]) {
    return kDESemaphoreArtboardPlatformMaterial;
  } else {
    // TODO(blair): What should the fallback platform be for semaphore?
    return kDESemaphoreArtboardPlatformWWW;
  }
}

@end
