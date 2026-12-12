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

#import "DECanvasEditorData+Utils.h"

#import <Model/DECanvasStateType.h>
#import <Model/DECommonPorts.h>
#import <Model/DELayer.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortModel.h>
#import <Model/DEValue.h>
#import <Model/NSNumber+DEIdentifier.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSArray+DAdditions.h>
#import <diamond/foundation/layer_defaults.h>

@implementation DECanvasEditorData (Utils)

+ (instancetype)_initWithLegacyDictionary:(NSDictionary<NSString *, id> *)d
{
  NSDictionary<NSString *, id> *const causeModel = DESafeDictionary(d[@"causeModel"]);
  const DECanvasStateType stateType = (DECanvasStateType)[causeModel[@"type"] unsignedIntegerValue];

  NSNumber *boxedIdentifier = d[@"identifier"];

  CGSize resizableSize = CGSizeZero;
  NSDictionary<NSString *, NSNumber *> *resizableDict = d[@"resizable"];
  if (resizableDict) {
    resizableSize = CGSizeMake([resizableDict[@"width"] floatValue], [resizableDict[@"height"] floatValue]);
  }
  switch (stateType) {
    case DECanvasStateTypeScreen: {
      CGPoint position = CGPointZero;
      NSDictionary<NSString *, NSNumber *> *positionDict = d[@"position"];
      if (positionDict) {
        position = CGPointMake([positionDict[@"x"] floatValue], [positionDict[@"y"] floatValue]);
      }
      return [[DECanvasEditorData alloc] initWithIdentifier:[boxedIdentifier deIdentifierValue]
                                                   position:position
                                              resizableSize:resizableSize];
    }
    case DECanvasStateTypeComponent:
    // This didn't exist for legacy canvas metadata.
    case DECanvasStateTypeUnknown:
    default:
      return nil;
  }
}

- (instancetype)initWithDictionaryRepresentation:(NSDictionary<NSString *, id> *)d
{
  // This dictionary should have at least the identifier.
  NSNumber *boxedIdentifier = d[@"identifier"];
  if (boxedIdentifier == nil) {
    return nil;
  }

  // This means we're using the legacy metadata
  // as renderRootIdentifier was only present there.
  if (d[@"renderRootIdentifier"]) {
    return [self.class _initWithLegacyDictionary:d];
  }

  CGSize resizableSize = CGSizeZero;
  NSDictionary<NSString *, NSNumber *> *resizableDict = d[@"resizable"];
  if (resizableDict) {
    resizableSize = CGSizeMake([resizableDict[@"width"] floatValue], [resizableDict[@"height"] floatValue]);
  }

  CGPoint position = CGPointZero;
  NSDictionary<NSString *, NSNumber *> *positionDict = d[@"position"];
  if (positionDict) {
    position = CGPointMake([positionDict[@"x"] floatValue], [positionDict[@"y"] floatValue]);
  }

  return [[DECanvasEditorData alloc] initWithIdentifier:[boxedIdentifier deIdentifierValue]
                                               position:position
                                          resizableSize:resizableSize];
}

- (NSDictionary<NSString *, id> *)dictionaryRepresentation
{
  NSMutableDictionary<NSString *, id> *d = [NSMutableDictionary dictionary];
  d[@"identifier"] = @(self.identifier);

  if (!CGPointEqualToPoint(self.position, CGPointZero)) {
    d[@"position"] = @{@"x" : @(self.position.x), @"y" : @(self.position.y)};
  }
  if (!CGSizeEqualToSize(self.resizableSize, CGSizeZero)) {
    d[@"resizable"] = @{@"width" : @(self.resizableSize.width), @"height" : @(self.resizableSize.height)};
  }
  return [d copy];
}

+ (nullable instancetype)newCanvasMetadataForComponent:(DEComponent *)component
                                              atOffset:(const CGPoint &)offset
                                            withValues:(DIdentifierDictionary<DEValue *> *const)values
{
  // Don't attempt to migrate canvas metadata for a non-layer component.
  if (!component.isLayer || component.layerHierarchy.root.sublayers.count == 0) {
    return nil;
  }

  // TODO: Use topLayers instead of accessing directly the root.
  DEIdentifier mainComponentLayerID = component.layerHierarchy.root.sublayers.lastObject.identifier;
  DEPatchInstance *mainComponentLayer = [component findPatchWithIdentifier:mainComponentLayerID];
  DEPortModel *sizePort = [mainComponentLayer findInputPortWithTag:DELayerPortTag::Size];
  DEValue *sizeVal = values[sizePort.identifier];

  diamond::engine::Float defaultScalarSize = diamond::engine::LayerDefaults::SCALAR_SIZE;
  CGSize componentSize = CGSizeMake(defaultScalarSize, defaultScalarSize);
  if (sizeVal) {
    diamond::engine::DimensionVec2 initialDimensionVec2 = sizeVal.dimensionVec2Value;
    if (initialDimensionVec2.x.asBool()) {
      componentSize.width = initialDimensionVec2.x.asScalar();
    }
    if (initialDimensionVec2.y.asBool()) {
      componentSize.height = initialDimensionVec2.y.asScalar();
    }
  }

  return [[DECanvasEditorData alloc] initWithIdentifier:DEIdentifierCreate()
                                               position:offset
                                          resizableSize:componentSize];
}

- (instancetype)canvasMetadataWithResizableSize:(CGSize)resizableSize
{
  return [[DECanvasEditorData alloc] initWithIdentifier:self.identifier
                                               position:self.position
                                          resizableSize:resizableSize];
}

@end
