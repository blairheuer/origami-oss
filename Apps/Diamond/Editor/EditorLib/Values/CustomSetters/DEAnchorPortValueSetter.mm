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

#import "DEAnchorPortValueSetter.h"

#import <EditorLib/DERendererInspector+Utils.h>
#import <EditorModel/DEModel.h>
#import <EngineTypeAdapter/objc_interop.h>
#import <Log/DLog.h>
#import <Model/DECommonPorts.h>
#import <Model/DELayer+Utils.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DETextAttributesModel.h>
#import <Model/DEValue.h>
#import <Renderer/DREditingLayerInfo.h>

@implementation DEAnchorPortValueSetter {
  DEValue *_anchorValue;
  DEValue *_positionValue;
  DEPatchInstance *_layer;
  DEPatchContainer *_currentContainer;
  CGSize _screenSize;

  DERendererInspector *_rendererInspector;
}

+ (instancetype)setterWithAnchorValue:(DEValue *)anchor
                                layer:(DEIdentifier)layer
                     currentContainer:(DEPatchContainer *)currentContainer
                           screenSize:(CGSize)screenSize
                    rendererInspector:(DERendererInspector *)rendererInspector
                       updatePosition:(BOOL)updatePosition
{
  DEAnchorPortValueSetter *setter = [[self alloc] init];
  if (!setter) {
    return nil;
  }

  setter->_anchorValue = anchor;
  setter->_rendererInspector = rendererInspector;
  setter->_currentContainer = currentContainer;
  setter->_screenSize = screenSize;

  // Don't do work unless we have to!
  if (updatePosition) {
    setter->_layer = [currentContainer findPatchWithIdentifier:layer];
    setter->_positionPort = [setter->_layer findInputPortWithTag:DELayerPortTag::Position];
    [setter _calculatePositionValue];
  }

  return setter;
}

- (void)_calculatePositionValue
{
  DREditingLayerInfo *layerInfo = [_rendererInspector layerInfoForEditingForLayerPatch:_layer.identifier loopIndex:0];

  // Find the current anchor value and calculate the Delta with the current one.
  diamond::engine::FloatVec2 currentAnchor = layerInfo.anchorPoint;
  DEFloatVec2 newAnchor = [_anchorValue floatVec2Value];

  DEFloatVec2 deltaAnchor = {
    .x = newAnchor.x - currentAnchor.x,
    .y = newAnchor.y - currentAnchor.y,
  };

  CGSize layerSize = layerInfo.boundingRectInRoot.size;
  diamond::engine::FloatVec3 layerPosition = layerInfo.position;

  // Then find the parent of the layer.
  DELayer *parent = [_currentContainer.layerHierarchy findParentOfLayerWithIdentifier:_layer.identifier];
  CGSize parentSize;

  // If there's no parent layer or is the top level, then the parent size is the screen size.
  if (!parent || parent.isTopLevelHierarchy) {
    parentSize = _screenSize;
  } else {
    parentSize = [_rendererInspector boundingRectForLayerPatch:parent.identifier loopIndex:0].size;
  }

  DEFloatVec3 updatedPostion = {
    .x = layerPosition.x + (deltaAnchor.x * (layerSize.width - parentSize.width)),
    .y = layerPosition.y + (deltaAnchor.y * (layerSize.height - parentSize.height)),
    .z = layerPosition.z,
  };

  _positionValue = [DEValue valueWithFloatVec3:updatedPostion];
}

- (DEValue *)anchorValue
{
  return _anchorValue;
}

- (DEValue *)updatedPositionValue
{
  return _positionValue;
}

@end
