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

#import "DESemaphoreReader.h"

#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>

#import <DEDevice/DEDeviceInfo.h>
#import <DEReportObjC/DEReportObjC.h>
#import <DesktopUIUtils/NSImage+DecodedImage.h>
#import <EditorLib/DECanvasScreenStateCreator.h>
#import <EditorLib/DEInsertionModel+LayerArrangementMutations.h>
#import <EditorLib/DEInsertionModel+Mutations.h>
#import <EditorLib/DEInsertionModel+Resources.h>
#import <EditorLib/DEModelController.h>
#import <EditorLib/DEPatchLibrary.h>
#import <EditorLib/DESemaphoreConstants.h>
#import <EditorLib/DESemaphoreHelper.h>
#import <EditorLib/DESemaphoreReaderState.h>
#import <EditorLib/NSError+DESemaphoreError.h>
#import <EditorLib/NSError+DESemaphoreWarning.h>
#import <EditorModel/DEInsertionModel.h>
#import <EditorRemodel/DEEditorFocus.h>
#import <EditorUtils/DEProspectiveResource.h>
#import <Log/DLog.h>
#import <Model/DEBuiltinInstance+Creation.h>
#import <Model/DECanvasEditorData.h>
#import <Model/DECanvasStateModel.h>
#import <Model/DECommonPatches.h>
#import <Model/DECommonPorts.h>
#import <Model/DEConnectionModel+Utils.h>
#import <Model/DELayer+Mutations.h>
#import <Model/DELayer+Utils.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DEPatchAndValuesModel.h>
#import <Model/DEPatchEditorData+Mutations.h>
#import <Model/DEPatchEditorData+Utils.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPatchModel+Utils.h>
#import <Model/DEPathModel.h>
#import <Model/DEPortModel.h>
#import <Model/DEResourceInfo.h>
#import <Semaphore/Semaphore-Swift.h>
#import <Utils/CGGeometry+DAdditions.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSArray+DAdditions.h>
#import <Utils/NSDictionary+DAdditions.h>
#import <Utils/NSImage+DEAdditions.h>
#import <ViewUtils/DEGraphicsUtils.h>
#import <diamond/utils/math.h>

NS_ASSUME_NONNULL_BEGIN

#pragma mark - DESemaphoreReader

static NSString *const kDESemaphoreReaderMinimumVersion = @"10";
static NSString *const kDESemaphoreReaderMaximumVersion = @"12";

static NSString *const kDEBlurEffectLayerPatchKind = @"private.layer.blur";
static NSString *const kDEBackgroundEffectLayerPatchKind = @"origami.BackgroundEffect";
static NSString *const kDEVariableBlurEffectPatchKind = @"builtin.variableBlurLayerEffect";

static const CGFloat kDESemaphoreLayerEffectHorizontalSpacing = 25;
static const CGFloat kDESemaphoreLayerEffectVerticalSpacing = 4;
static const CGFloat kDESemaphoreLayerEffectGraphVerticalSpacing = 15;
static NSUInteger kDESemaphoreReaderExcessiveLayerCountThreshold = 100;

static BOOL deSemaphoreFillRequiresContainerBoundsLayer(DESemaphoreFill *_Nullable fill,
                                                        BOOL supportsNativeBackgroundFill)
{
  if (!fill || fill.color) {
    return NO;
  }

  const BOOL isNativeGradient =
    supportsNativeBackgroundFill && [fill.type isEqualToString:kDESemaphoreFillTypeGradient] && fill.gradient;
  return !isNativeGradient;
}

@interface DESemaphoreReader ()

/// What source this is reading from.
@property (nonatomic, readonly, assign) DESemaphoreSource source;

@end

@implementation DESemaphoreReader {
  CGPoint _insertionPosition;
  DEPatchLibrary *_patchLibrary;
  DEDeviceInfo *_device;
  BOOL _anchorCenterRootLayers;
  BOOL _useScreensForArtboards;
  CGPoint _originForArtboards;
  BOOL _screensHaveSublayerStackingPort;

  NSUInteger _majorVersion;
  NSUInteger _minorVersion;
  DESemaphoreSource _source;
  CGFloat _sourceScale;

  NSDictionary<NSString *, DEProspectiveResource *> *_prospectiveImageResources;
  NSSet<NSString *> *_emptyImageResources;
  NSMapTable<DESemaphoreGroupLayer *, DESemaphoreLayer *> *_backgroundBlurMasksByWrapper;
}

+ (void)processSemaphore:(nullable NSArray<id> *)semaphore
            patchLibrary:(DEPatchLibrary *)patchLibrary
                  device:(nullable DEDeviceInfo *)device
  anchorCenterRootLayers:(BOOL)anchorCenterRootLayers
       insertionPosition:(CGPoint)insertionPosition
    useInsertionPosition:(BOOL)useInsertionPosition
  useScreensForArtboards:(BOOL)useScreensForArtboards
      originForArtboards:(CGPoint)originForArtboards
                  source:(DESemaphoreSource)source
                callback:(DESemaphoreReaderCallback)callback
{
  if (!semaphore) {
    NSError *error = [NSError semaphoreErrorNoSemaphoreData];
    callback(nil, nil, nil, error);
    return;
  }

  DESemaphoreReader *reader = [DESemaphoreReader new];
  if (!reader) {
    NSError *error = [NSError semaphoreErrorInitFailed];
    callback(nil, nil, nil, error);
    return;
  }

  reader->_patchLibrary = patchLibrary;
  reader->_device = device;
  reader->_anchorCenterRootLayers = anchorCenterRootLayers;
  reader->_useScreensForArtboards = useScreensForArtboards;
  reader->_originForArtboards = originForArtboards;
  reader->_source = source;
  reader->_backgroundBlurMasksByWrapper = [NSMapTable strongToStrongObjectsMapTable];

  // Adjust insertion point based on desired layout.
  if (!useInsertionPosition) {
    // Not specified, so leave as CGPointZero to indicate no adjustment.
    reader->_insertionPosition = CGPointZero;
  } else if (anchorCenterRootLayers) {
    // If we want to anchor center the root layers, then we don't need to adjust the insertion point to top-left.
    reader->_insertionPosition = insertionPosition;
  } else {
    // Adjust insertion point to be in top-left coordinates.
    reader->_insertionPosition = (CGPoint) {
      .x = device.screenSize.width * 0.5 + insertionPosition.x,
      .y = device.screenSize.height * 0.5 + insertionPosition.y,
    };
  }

  dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
    [reader _processSemaphore:semaphore callback:callback];
  });
}

static DELayer *deSemaphoreLayerHierarchy(DEPatchInstance *patch)
{
  return deSemaphoreLayerHierarchyWithSublayers(patch, @[]);
}

static DELayer *deSemaphoreLayerHierarchyWithSublayers(DEPatchInstance *_Nullable patch,
                                                       NSArray<DELayer *> *_Nullable sublayers)
{
  return [DELayer modelWithIdentifier:patch.identifier sublayers:sublayers ?: @[] maskedLayers:@[]];
}

- (void)_processSemaphore:(NSArray *)commands callback:(DESemaphoreReaderCallback)callback
{
  NSError *error = nil;

  // Process semaphore into command types.
  NSMutableArray<NSDictionary *> *semaphoreInits = [NSMutableArray new];
  NSMutableArray<DESemaphoreImage *> *semaphoreImages = [NSMutableArray new];
  NSMutableArray<DESemaphoreLayer *> *semaphoreLayers = [NSMutableArray new];

  for (NSDictionary *command : commands) {
    if ([command[@"operation"] isEqualToString:@"newLayer"]) {
      [semaphoreLayers addObject:command[@"data"]];
    } else if ([command[@"operation"] isEqualToString:@"addImage"]) {
      [semaphoreImages addObject:command[@"data"]];
    } else if ([command[@"operation"] isEqualToString:@"initializeSemaphore"]) {
      [semaphoreInits addObject:command[@"data"]];
    } else {
      error = [NSError semaphoreErrorUnsupportedCommand:command[@"operation"]];
      callback(nil, nil, nil, error);
      return;
    }
  }

  // Process inits
  NSDictionary *semaphoreInit = semaphoreInits.firstObject;
  diamond::engine::FloatVec2 sizeFloatVec2 = {_device.screenSize.width, _device.screenSize.height};
  DEValue *size = [DEValue valueWithDimensionVec2:DimensionVec2Make(sizeFloatVec2)];

  DESemaphoreReaderState *state = [[DESemaphoreReaderState alloc] rootStateWithParentSize:size semaphoreSource:_source];

  if (semaphoreInit[@"version"] == nil) {
    error = [NSError semaphoreErrorVersionMissing];
  } else {
    NSString *version = [NSString stringWithFormat:@"%@", semaphoreInit[@"version"]];
    NSString *minVersion = kDESemaphoreReaderMinimumVersion;
    NSString *maxVersion = kDESemaphoreReaderMaximumVersion;
    if ([version compare:minVersion options:NSNumericSearch] == NSOrderedAscending) {
      error = [NSError semaphoreErrorVersion:version belowMinimum:minVersion];
    } else if ([version compare:maxVersion options:NSNumericSearch] == NSOrderedDescending) {
      error = [NSError semaphoreErrorVersion:version aboveMaximum:maxVersion];
    }
    NSArray<NSString *> *components = [version componentsSeparatedByString:@"."];
    _majorVersion = components.count > 0 ? [components[0] integerValue] : 0;
    _minorVersion = components.count > 1 ? [components[1] integerValue] : 0;
  }

  if (error) {
    callback(nil, nil, nil, error);
    return;
  }

  // Grab scale
  if (NSNumber *const density = DESafeNumber(semaphoreInit[@"density"]); density.floatValue > 0.) {
    _sourceScale = density.floatValue;
  } else {
    _sourceScale = 2; // Assume 2x if we do not know as this is what it probably is.
  }

  // Add Images
  _prospectiveImageResources = [self addImages:semaphoreImages state:state error:&error];
  if (error) {
    callback(nil, nil, nil, error);
    return;
  }

  // Determine if we have a sublayer stacking port for screens.
  {
    const DELibraryInstance libraryInstance =
      [_patchLibrary defaultNewInstanceForPrototype:DEPatchPrototypeScreenForPlatform(_device.platform)];
    _screensHaveSublayerStackingPort =
      [libraryInstance.instance findInputPortWithTag:DELayerPortTag::SublayerStacking] != nil;
  }

  // Add Layers
  semaphoreLayers = [self _shiftRootLayers:semaphoreLayers state:state];

  DESemaphoreLayerArray *sublayers = [[DESemaphoreLayerArray alloc] initWithLayers:semaphoreLayers];

  NSArray<DELayer *> *sublayerHierarchies = [self addLayers:sublayers state:state error:&error];
  if (error) {
    callback(nil, nil, nil, error);
    return;
  }

  DELayer *layerHierarchy = deSemaphoreLayerHierarchyWithSublayers(nil, sublayerHierarchies);

  // Anchor center the root layers, if desired. Useful when the semaphore is a component that
  // isn't initially positioned on the screen, like GlyphKit (but bad for something like InterfaceKit).
  if (_anchorCenterRootLayers) {
    [self _anchorCenterRootLayersInLayerHierachy:layerHierarchy state:state];
  }

  // Empty root to hold all patches and layer hierarchy in insertion model.
  DERoot *const root = [DERoot rootWithIdentifier:DEIdentifierInvalid
                                       patchGraph:[DEPatchGraph patchGraphWithPatches:(id)state.patches
                                                                          connections:state.connections]
                                   layerHierarchy:[DELayerHierarchy newWithRoot:layerHierarchy]];

  DEInsertionModel *insertionModel = [DEInsertionModel modelWithPatch:root values:[state.values copy]];
  insertionModel = [insertionModel insertionModelWithChangedExternalComponents:state.insertedExternalComponentMains];

  // Handle masking.
  BOOL hadInvalidMasking = NO;
  insertionModel = [self _insertionModel:insertionModel
                 withMasksToMaskedLayers:state.masksToMaskedLayers
                       hadInvalidMasking:&hadInvalidMasking];
  if (hadInvalidMasking) {
    DESemaphoreAddWarning([NSError semaphoreWarningForInvalidMask]);
  }

  // Check if we need to warn for excessive layer count. Since we only insert layers as a result of
  // semaphore, we can just check the subpatch count directly to know how many layers would be inserted.
  if (root.patchGraph.patches.count > kDESemaphoreReaderExcessiveLayerCountThreshold) {
    DESemaphoreAddWarning([NSError semaphoreWarningForExcessiveLayerCount:root.patchGraph.patches.count]);
  }

  // Success, return everything!
  callback(
    insertionModel, _prospectiveImageResources.allValues, state.warnings.count ? [state.warnings copy] : nil, nil);
}

- (DEInsertionModel *)_insertionModel:(DEInsertionModel *)insertionModel
              withMasksToMaskedLayers:(NSDictionary *)masksToMaskedLayers
                    hadInvalidMasking:(BOOL *)hadInvalidMasking
{
  DEInsertionModel *result = insertionModel;

  NSMutableDictionary *values = [insertionModel.values mutableCopy];

  for (NSNumber *maskLayer in masksToMaskedLayers) {
    DEIdentifier maskLayerIdentifier = [maskLayer deIdentifierValue];
    NSArray *maskedLayers = masksToMaskedLayers[maskLayer];
    DEInsertionModel *maskLayerResult = nil;
    if (maskedLayers.count > 0) {
      maskLayerResult = [result maskLayerID:maskLayerIdentifier withMaskedLayerIDs:maskedLayers];
    }
    if (maskLayerResult) {
      // Semaphore doesn't expect the alpha channel on the mask layer to affect the display of the masked layers, but
      // we adjust their display based on this, so we need to force the alpha to 1.0.
      if (self.source == DESemaphoreSourceSketch) {
        DEPatchInstance *maskPatchInstance = [maskLayerResult.patch findPatchWithIdentifier:maskLayerIdentifier];
        if (maskPatchInstance) {
          DEPortModel *backgroundColorPort = [maskPatchInstance findInputPortWithTag:DELayerPortTag::BackgroundColor];
          if (backgroundColorPort) {
            DEValue *color = values[@(backgroundColorPort.identifier)];
            DEFloatVec4 colorVector;
            if (color) {
              colorVector = color.gradientColorValue.getFirstColor();
              colorVector.w = 1.0;
            } else {
              colorVector = (DEFloatVec4) {1.0, 1.0, 1.0, 1.0};
            }
            values[@(backgroundColorPort.identifier)] = [DEValue valueWithColorSRGBComponents:colorVector];
          }
        }
      }
      result = maskLayerResult;
    }

    // The masking was invalid if (1) we did not get a mask result containing it or (2) the source
    // is Sketch and we had 1 or fewer masked layers (because when the source is Sketch, we insert
    // the mask layer inside itself to show contents, so having one masked layer still indicates
    // an issue where a mask layer had no real masked layers.
    if (!maskLayerResult || (self.source == DESemaphoreSourceSketch && maskedLayers.count <= 1)) {
      *hadInvalidMasking = YES;
    }
  }

  return [result insertionModelWithValues:values];
}

// When semaphore isn't in an artboard, the coordinates can seem somewhat random, so let's shift them
// together to the top/left of the device, so that they will at least be visible.
- (NSMutableArray<DESemaphoreLayer *> *)_shiftRootLayers:(NSMutableArray<DESemaphoreLayer *> *)rootLayers
                                                   state:(DESemaphoreReaderState *)state
{
  CGPoint artboardMin = CGPointMake(CGFLOAT_MAX, CGFLOAT_MAX);
  CGPoint otherMin = CGPointMake(CGFLOAT_MAX, CGFLOAT_MAX);

  // Find the minimum x and y values for artboards and other layers separately.
  for (DESemaphoreLayer *layer in rootLayers) {
    if (DESafeCastToClass(layer, DESemaphoreArtboardLayer)) {
      artboardMin = (CGPoint) {
        .x = MIN(artboardMin.x, layer.frame.x),
        .y = MIN(artboardMin.y, layer.frame.y),
      };
    } else {
      otherMin = (CGPoint) {
        .x = MIN(otherMin.x, layer.frame.x),
        .y = MIN(otherMin.y, layer.frame.y),
      };
    }
  }

  const BOOL hasArtboardMin = artboardMin.x < CGFLOAT_MAX && artboardMin.y < CGFLOAT_MAX;
  const BOOL hasOtherMin = otherMin.x < CGFLOAT_MAX && otherMin.y < CGFLOAT_MAX;

  // Shift all the root layers by the minimum x and y, so that those values become zero.
  if (hasArtboardMin || hasOtherMin) {
    NSMutableArray<DESemaphoreLayer *> *result = [NSMutableArray new];
    for (DESemaphoreLayer *layer in rootLayers) {
      if (DESafeCastToClass(layer, DESemaphoreArtboardLayer)) {
        if (hasArtboardMin) {
          layer.frame.x = layer.frame.x - artboardMin.x + _originForArtboards.x;
          layer.frame.y = layer.frame.y - artboardMin.y + _originForArtboards.y;
        }
      } else {
        if (hasOtherMin) {
          layer.frame.x = layer.frame.x - otherMin.x + _insertionPosition.x;
          layer.frame.y = layer.frame.y - otherMin.y + _insertionPosition.y;
        }
      }
      [result addObject:layer];
    }
    rootLayers = result;
  }

  return rootLayers;
}

#pragma mark - Preprocessing

static DESemaphoreLayer *deSemaphoreLayerConvertShape(DESemaphoreShapeLayer *sublayer)
{
  DESemaphoreLayer *modifiedSublayer = sublayer;

  // If the shape path is empty, just turn it into a rectangle. Sometimes shape types are returned
  // when only the border is used.
  if (sublayer.path == nil || sublayer.path.count == 0) {
    return [DESemaphoreRectangleLayer fromLayer:sublayer];
  }

  // Grab the path from the shape layer.
  DEValue *layerPathValue = deSemaphoreUnstructuredPathValueForLayerData(sublayer);
  if (!layerPathValue) {
    return sublayer;
  }

  // Convert any polygon shapes that may have extra spacing. First check if we still have a shape layer
  if (DESemaphoreShapeLayer *shape = DESafeCastToClass(modifiedSublayer, DESemaphoreShapeLayer)) {
    modifiedSublayer = deSemaphoreLayerConvertStarOrPolygonShape(shape, layerPathValue);
  }

  return modifiedSublayer;
}

static DESemaphoreShapeLayer *deSemaphoreLayerConvertStarOrPolygonShape(DESemaphoreShapeLayer *sublayer,
                                                                        DEValue *layerPathValue)
{
  CGRect layerFrame = [sublayer.frame toCGRect];

  // Compute the frame of the path.
  const auto r = layerPathValue.pathValue.enginePath.boundingBox();
  CGRect pathFrame = CGRectMake(r.xPos(), r.yPos(), r.width(), r.height());
  if (CGRectIsNull(pathFrame) || CGRectIsInfinite(pathFrame) || CGRectHasNaNs(pathFrame) ||
      CGRectGetWidth(pathFrame) <= 0 || CGRectGetHeight(pathFrame) <= 0) {
    return sublayer;
  }

  // If the the frame sizes are close enough, then we are okay and can return without changes.
  const CGFloat tolerance = 0.0001; // Loose, but shouldn't have false positives.
  if (CGSizeEqualToSizeWithTolerance(layerFrame.size, pathFrame.size, tolerance)) {
    return sublayer;
  }

  // If different, then we need to shift everything by the path frame's origin.
  const CGPoint offset = pathFrame.origin;
  DESemaphorePoint * (^pointInPathFrame)(DESemaphorePoint *) = ^DESemaphorePoint *(DESemaphorePoint *point) {
    DESemaphorePoint *const remapped = [point copyWithOffset:CGPointZero];
    remapped.x = (point.x * CGRectGetWidth(layerFrame) - CGRectGetMinX(pathFrame)) / CGRectGetWidth(pathFrame);
    remapped.y = (point.y * CGRectGetHeight(layerFrame) - CGRectGetMinY(pathFrame)) / CGRectGetHeight(pathFrame);
    return remapped;
  };

  sublayer.frame.x = layerFrame.origin.x + offset.x;
  sublayer.frame.y = layerFrame.origin.y + offset.y;
  sublayer.frame.width = pathFrame.size.width;
  sublayer.frame.height = pathFrame.size.height;

  // Adjust all the instructions in the path.
  sublayer.path = [sublayer.path map:^id(DESemaphorePathCommand *instruction) {
    // Adjust every point the instruction.
    if (instruction.curveFrom) {
      instruction.curveFrom = pointInPathFrame(instruction.curveFrom);
    }
    if (instruction.curveTo) {
      instruction.curveTo = pointInPathFrame(instruction.curveTo);
    }
    if (instruction.point) {
      instruction.point = pointInPathFrame(instruction.point);
    }
    return instruction;
  }];

  return sublayer;
}

/// Returns a group that can be used to wrap the given sublayer.
static DESemaphoreGroupLayer *deSemaphoreGetGroupWrapper(DESemaphoreLayer *const sublayer)
{
  // Create a group container
  DESemaphoreGroupLayer *const group = [DESemaphoreGroupLayer new];
  group.frame = sublayer.frame;
  group.name = sublayer.name;

  // strip metadata to sublayer's layout metadata only
  {
    DESemaphoreLayerMetadata *const meta = [DESemaphoreLayerMetadata new];
    meta.layout = sublayer.metadata.layout;
    group.metadata = meta;
  }

  // Keep the layout properties but disable layout inside
  {
    DESemaphoreLayout *const layout = [sublayer.layout copy];
    layout.isEnabled.val = @NO;
    group.layout = layout;
  }

  return group;
}

static void deSemaphoreMoveNodeLevelAppearanceToGroup(DESemaphoreLayer *layer, DESemaphoreGroupLayer *group);

static void deSemaphoreStripNodeLevelAppearance(DESemaphoreLayer *layer);

static BOOL deSemaphoreLayerCanUseSingleFillBlendModeDirectly(DESemaphoreLayer *const layer)
{
  const BOOL hasNonDefaultNodeBlendMode = layer.blendMode != nil && ![layer.blendMode isEqualToString:@"normal"];
  if (DESafeCastToClass(layer, DESemaphoreLayersLayer) || hasNonDefaultNodeBlendMode || layer.border != nil ||
      layer.borders.count > 0 || layer.gradientBorder != nil || layer.gradientBorders.count > 0 ||
      layer.innerShadows.count > 0 || layer.shadows.count > 0) {
    return NO;
  }

  for (DESemaphoreEffect *const effect in layer.effects) {
    if (effect.visible == nil || [effect.visible.val boolValue]) {
      return NO;
    }
  }

  return YES;
}

static void deSemaphoreLayerReplaceFill(DESemaphoreLayer *const layer, DESemaphoreFill *_Nullable fill)
{
  layer.fill = fill;
  layer.fills = fill ? @[ fill ] : nil;
  layer.gradientFill = nil;
  if (DESemaphoreTextLayer *const textLayer = DESafeCastToClass(layer, DESemaphoreTextLayer)) {
    [textLayer setFillTextColor:fill.color];
  }
}

// If a layer has multiple fills, we need to convert the fills into multiple layers because we
// do not have the concept of fills, but rather layers. If the layer is a group, then we can
// add the fills as layers at the bottom of it. If the layer is not a group, then we convert it
// into a group with a copy of the layer for each fill, stacked so that it will render the same.
static DESemaphoreLayer *deSemaphoreLayerConvertMultipleFills(DESemaphoreLayer *sublayer, DESemaphoreReaderState *state)
{
  NSArray<DESemaphoreFill *> *const fills = sublayer.fills;
  const NSUInteger fillCount = fills.count;
  DESemaphoreFill *const firstFill = fills.firstObject;
  NSString *const fillBlendMode = firstFill.blendMode;
  if (fillCount <= 1 && fillBlendMode == nil) {
    return sublayer;
  }

  if (fillCount == 1 && fillBlendMode != nil && deSemaphoreLayerCanUseSingleFillBlendModeDirectly(sublayer)) {
    sublayer.blendMode = fillBlendMode;
    firstFill.blendMode = nil;
    if ([sublayer.fill.blendMode isEqualToString:fillBlendMode]) {
      sublayer.fill.blendMode = nil;
    }
    if ([sublayer.gradientFill.blendMode isEqualToString:fillBlendMode]) {
      sublayer.gradientFill.blendMode = nil;
    }
    return sublayer;
  }

  NSString * (^fillName)(NSUInteger) = ^(NSUInteger idx) {
    return [NSString stringWithFormat:@"%@ - Fill %lu", sublayer.name, (fillCount - idx - 1)];
  };

  if (auto *const groupLayer = DESafeCastToClass(sublayer, DESemaphoreGroupLayer)) {
    // If this is a group, then we can just copy the fills into the sublayers.

    // Create a rectangle template for each fill.
    DESemaphoreRectangleLayer *const mutableSublayerTemplate = DESafeCastToClass(
      [deSemaphoreResetPositionData([DESemaphoreRectangleLayer fromLayer:sublayer]) copy], DESemaphoreRectangleLayer);
    if (!mutableSublayerTemplate) {
      return sublayer;
    }
    deSemaphoreStripNodeLevelAppearance(mutableSublayerTemplate);
    deSemaphoreLayerReplaceFill(mutableSublayerTemplate, nil);

    // Figure out whether we want the sublayers on top of bottom of the fills.
    const BOOL reverse = state.semaphoreSource == DESemaphoreSourceFigma && deSemaphoreLayerLayoutEnabled(groupLayer) &&
      deSemaphoreLayerSublayerStacking(groupLayer, state.semaphoreSource) ==
        diamond::engine::SublayerStacking::LastOnTop;

    NSMutableArray<DESemaphoreLayer *> *const sublayers = [NSMutableArray array];

    // Add the existing sublayers on top (or bottom based on reverse) of the fill layers.
    void (^addGroupLayersToSublayers)(void) = ^(void) {
      [groupLayer.layers forEachWithLayerFunc:^(DESemaphoreLayer *_Nonnull groupSublayer) {
        [sublayers addObject:groupSublayer];
      }];
    };

    // Reverse order so add these on top of fills.
    if (reverse) {
      addGroupLayersToSublayers();
    }

    // Add a copy for each fill as a sublayer of the group.
    NSArray<DESemaphoreFill *> *const orderedFills = reverse ? fills.reverseObjectEnumerator.allObjects : fills;
    [orderedFills enumerateObjectsUsingBlock:^(DESemaphoreFill *_Nonnull fill, NSUInteger idx, BOOL *_Nonnull stop) {
      DESemaphoreLayer *mutableSublayer = [mutableSublayerTemplate copy];
      mutableSublayer.name = fillName(idx);
      deSemaphoreLayerReplaceFill(mutableSublayer, fill);
      mutableSublayer.blendMode = fill.blendMode;
      fill.blendMode = nil;
      [sublayers addObject:mutableSublayer];
    }];

    // Normal order so add these below the fills.
    if (!reverse) {
      addGroupLayersToSublayers();
    }

    // Update the sublayers.
    groupLayer.layers = [[DESemaphoreLayerArray alloc] initWithLayers:sublayers];

    // Clear the old fills.
    deSemaphoreLayerReplaceFill(groupLayer, nil);

    return groupLayer;
  } else {
    // Create a template for the sublayers, repositioned
    DESemaphoreLayer *const mutableSublayerTemplate = [deSemaphoreResetPositionData(sublayer) copy];
    if (!mutableSublayerTemplate) {
      return sublayer;
    }

    // Create a group container
    DESemaphoreGroupLayer *const group = deSemaphoreGetGroupWrapper(sublayer);
    deSemaphoreMoveNodeLevelAppearanceToGroup(sublayer, group);
    deSemaphoreStripNodeLevelAppearance(mutableSublayerTemplate);
    deSemaphoreLayerReplaceFill(mutableSublayerTemplate, nil);

    // Add a copy for each fill as a sublayer of the group.
    NSMutableArray<DESemaphoreLayer *> *fillSublayers = [NSMutableArray array];
    [fills enumerateObjectsUsingBlock:^(DESemaphoreFill *_Nonnull fill, NSUInteger idx, BOOL *_Nonnull stop) {
      DESemaphoreLayer *mutableSublayer = [mutableSublayerTemplate copy];
      mutableSublayer.name = fillName(idx);
      deSemaphoreLayerReplaceFill(mutableSublayer, fill);
      mutableSublayer.blendMode = fill.blendMode;
      fill.blendMode = nil;
      [fillSublayers addObject:mutableSublayer];
    }];

    // A group shadow follows its rectangular bounds rather than the shared geometry of its generated
    // paint layers. Render the node shadow from an invisible copy of that geometry instead.
    if (sublayer.shadows.count > 0) {
      DESemaphoreLayer *const shadowLayer = [mutableSublayerTemplate copy];
      shadowLayer.name = [sublayer.name stringByAppendingString:@" - Shadow"];
      DESemaphoreFill *const transparentFill = [DESemaphoreFill new];
      transparentFill.type = kDESemaphoreFillTypeColor;
      transparentFill.color = [[DESemaphoreColor alloc] initWithR:0 g:0 b:0 a:0];
      deSemaphoreLayerReplaceFill(shadowLayer, transparentFill);
      shadowLayer.border = nil;
      shadowLayer.borders = nil;
      shadowLayer.shadows = sublayer.shadows;
      group.shadows = nil;
      [fillSublayers insertObject:shadowLayer atIndex:0];
    }
    group.layers = [[DESemaphoreLayerArray alloc] initWithLayers:fillSublayers];
    return group;
  }
}

static DESemaphoreLayer *deSemaphoreLayerConvertImageCropFill(DESemaphoreLayer *const sublayer)
{
  // Check that this has one fill. Should be called after flattening layers to have only one fill.
  NSArray<DESemaphoreFill *> *const fills = sublayer.fills;
  if (fills.count == 0) {
    return sublayer;
  } else if (fills.count > 1) {
    DECReportMustFix(@"This should be called after flattening multiple fills to one fill per layer.");
    return sublayer;
  }

  // Return as is if this is not an image crop fill with a crop frame to apply.
  DESemaphoreFill *const fill = fills.firstObject;
  if (![fill.type isEqualToString:kDESemaphoreFillTypeImage] ||
      ![fill.behavior isEqualToString:kDESemaphoreFillBehaviorCrop] || fill.cropFrame == nil) {
    return sublayer;
  }

  NullableBool *const yesNullableBool = [[NullableBool alloc] initWithBoolean:YES];

  // We have a crop, so we need to wrap this in a group to clip it and shift it.
  DESemaphoreGroupLayer *const group = deSemaphoreGetGroupWrapper(sublayer);
  deSemaphoreMoveNodeLevelAppearanceToGroup(sublayer, group);
  if (DESemaphoreRectangleLayer *const rectangle = DESafeCastToClass(sublayer, DESemaphoreRectangleLayer)) {
    [group copyCornersFromRectangle:rectangle];
  }

  // Make sure that we clip our contents so that we will clip the image sublayer.
  group.clip = yesNullableBool;

  // Copy the sublayer and adjust the positioning based on the crop.
  DESemaphoreLayer *const mutableSublayer = deSemaphoreResetPositionData(sublayer);
  deSemaphoreStripNodeLevelAppearance(mutableSublayer);
  if (DESemaphoreRectangleLayer *const rectangle = DESafeCastToClass(mutableSublayer, DESemaphoreRectangleLayer)) {
    [rectangle clearCorners];
  }
  mutableSublayer.name = [sublayer.name stringByAppendingString:@" Crop"];
  mutableSublayer.frame = fill.cropFrame;

  // Apply the crop rotation inside the clipped wrapper.
  mutableSublayer.rotation = fill.cropRotation;

  // IMPORTANT: Adjust the fill to not be crop so that we don't keep applying recursively.
  // The cropped fill acts like a stretch to fill whatever crop frame is provided.
  mutableSublayer.fill.behavior = kDESemaphoreFillBehaviorStretch;
  mutableSublayer.fills = @[ mutableSublayer.fill ];
  mutableSublayer.opacity = mutableSublayer.fill.opacity;
  mutableSublayer.fill.opacity = nil;

  // Need to copy some elements from the layer to the group to maintain appearance/behavior.
  group.border = mutableSublayer.border;
  mutableSublayer.border = nil;
  group.borders = mutableSublayer.borders;
  mutableSublayer.borders = nil;

  // Set updated layer as sublayers for group and return group in place of layer.
  group.layers = [[DESemaphoreLayerArray alloc] initWithLayers:@[ mutableSublayer ]];
  return group;
}

static void deSemaphoreMoveNodeLevelAppearanceToGroup(DESemaphoreLayer *const layer, DESemaphoreGroupLayer *const group)
{
  group.visible = layer.visible;
  group.rotation = layer.rotation;
  group.opacity = layer.opacity;
  group.blendMode = layer.blendMode;
  group.innerShadows = layer.innerShadows;
  group.shadows = layer.shadows;
  group.effects = layer.effects;
  group.isFlippedHorizontal = layer.isFlippedHorizontal;
  group.isFlippedVertical = layer.isFlippedVertical;
  group.mask = layer.mask;
  group.maskTypeValue = layer.maskTypeValue;
  group.ignoreMask = layer.ignoreMask;
}

static void deSemaphoreStripNodeLevelAppearance(DESemaphoreLayer *const layer)
{
  layer.visible = nil;
  layer.rotation = nil;
  layer.opacity = nil;
  layer.blendMode = nil;
  layer.innerShadows = nil;
  layer.shadows = nil;
  layer.effects = nil;
  layer.isFlippedHorizontal = nil;
  layer.isFlippedVertical = nil;
  layer.mask = nil;
  layer.maskTypeValue = nil;
  layer.ignoreMask = nil;
}

static DESemaphoreLayer *deSemaphoreLayerWrapBackgroundBlurIfNeeded(
  DESemaphoreLayer *const layer,
  NSMapTable<DESemaphoreGroupLayer *, DESemaphoreLayer *> *const backgroundBlurMasksByWrapper)
{
  if (DESafeCastToClass(layer, DESemaphoreLayersLayer)) {
    return layer;
  }

  BOOL hasBackgroundBlur = NO;
  for (DESemaphoreEffect *const effect in layer.effects) {
    const BOOL effectIsVisible = effect.visible == nil || [effect.visible.val boolValue];
    if (effectIsVisible && [effect.type isEqualToString:@"BACKGROUND_BLUR"]) {
      hasBackgroundBlur = YES;
      break;
    }
  }
  if (!hasBackgroundBlur) {
    return layer;
  }

  DESemaphoreGroupLayer *const group = deSemaphoreGetGroupWrapper(layer);
  deSemaphoreMoveNodeLevelAppearanceToGroup(layer, group);

  if (DESemaphoreRectangleLayer *const rectangle = DESafeCastToClass(layer, DESemaphoreRectangleLayer)) {
    [group copyCornersFromRectangle:rectangle];
    group.clip = [[NullableBool alloc] initWithBoolean:YES];
  }

  DESemaphoreLayer *const contentLayer = deSemaphoreResetPositionData(layer);
  contentLayer.layout.position = kDESemaphoreLayoutPositionRelative;
  deSemaphoreStripNodeLevelAppearance(contentLayer);
  contentLayer.name = [layer.name stringByAppendingString:@" Contents"];

  NSMutableArray<DESemaphoreLayer *> *const layers = [NSMutableArray new];
  if (!DESafeCastToClass(layer, DESemaphoreRectangleLayer)) {
    if (layer.shadows.count > 0) {
      DESemaphoreLayer *const shadowLayer = [contentLayer copy];
      shadowLayer.name = [layer.name stringByAppendingString:@" Shadow"];
      DESemaphoreFill *const transparentFill = [DESemaphoreFill new];
      transparentFill.type = kDESemaphoreFillTypeColor;
      transparentFill.color = [[DESemaphoreColor alloc] initWithR:0 g:0 b:0 a:0];
      deSemaphoreLayerReplaceFill(shadowLayer, transparentFill);
      shadowLayer.border = nil;
      shadowLayer.borders = nil;
      shadowLayer.shadows = layer.shadows;
      group.shadows = nil;
      [layers addObject:shadowLayer];
    }

    DESemaphoreLayer *const maskLayer = [contentLayer copy];
    maskLayer.name = [layer.name stringByAppendingString:@" Mask"];
    DESemaphoreFill *const maskFill = [DESemaphoreFill new];
    maskFill.type = kDESemaphoreFillTypeColor;
    maskFill.color = [[DESemaphoreColor alloc] initWithR:1 g:1 b:1 a:1];
    deSemaphoreLayerReplaceFill(maskLayer, maskFill);
    maskLayer.border = nil;
    maskLayer.borders = nil;
    maskLayer.mask = [[NullableBool alloc] initWithBoolean:YES];
    [layers addObject:maskLayer];
    [backgroundBlurMasksByWrapper setObject:maskLayer forKey:group];
  }
  [layers addObject:contentLayer];
  group.layers = [[DESemaphoreLayerArray alloc] initWithLayers:layers];
  return group;
}

static DESemaphoreLayer *deSemaphoreLayerWrapImageFillIfNeeded(DESemaphoreLayer *layer)
{
  if (![layer.fill.type isEqualToString:kDESemaphoreFillTypeImage]) {
    return layer;
  }

  const BOOL isEllipse = DESafeCastToClass(layer, DESemaphoreEllipseLayer) != nil;
  const BOOL isShape = DESafeCastToClass(layer, DESemaphoreShapeLayer) != nil;
  if (!isEllipse && !isShape) {
    return layer;
  }

  DESemaphoreRectangleLayer *const imageLayer = DESafeCastToClass(
    [DESemaphoreRectangleLayer fromLayer:deSemaphoreResetPositionData(layer)], DESemaphoreRectangleLayer);
  if (!imageLayer) {
    return layer;
  }

  DESemaphoreGroupLayer *const group = deSemaphoreGetGroupWrapper(layer);
  deSemaphoreMoveNodeLevelAppearanceToGroup(layer, group);

  DESemaphoreLayer *const maskLayer = deSemaphoreResetPositionData(layer);
  deSemaphoreStripNodeLevelAppearance(maskLayer);
  maskLayer.name = [layer.name stringByAppendingString:@" Mask"];
  maskLayer.border = nil;
  maskLayer.borders = nil;
  DESemaphoreFill *const maskFill = [DESemaphoreFill new];
  maskFill.type = kDESemaphoreFillTypeColor;
  maskFill.color = [[DESemaphoreColor alloc] initWithR:1 g:1 b:1 a:1];
  deSemaphoreLayerReplaceFill(maskLayer, maskFill);
  maskLayer.mask = [[NullableBool alloc] initWithBoolean:YES];

  deSemaphoreStripNodeLevelAppearance(imageLayer);
  imageLayer.name = [layer.name stringByAppendingString:@" Image"];
  imageLayer.border = nil;
  imageLayer.borders = nil;
  imageLayer.opacity = imageLayer.fill.opacity;
  imageLayer.fill.opacity = nil;

  NSMutableArray<DESemaphoreLayer *> *const layers = [NSMutableArray arrayWithObjects:maskLayer, imageLayer, nil];
  if (layer.border || layer.borders.count > 0) {
    DESemaphoreLayer *const borderLayer = deSemaphoreResetPositionData(layer);
    deSemaphoreStripNodeLevelAppearance(borderLayer);
    borderLayer.name = [layer.name stringByAppendingString:@" Border"];
    deSemaphoreLayerReplaceFill(borderLayer, nil);
    borderLayer.ignoreMask = [[NullableBool alloc] initWithBoolean:YES];
    [layers addObject:borderLayer];
  }

  group.layers = [[DESemaphoreLayerArray alloc] initWithLayers:layers];
  return group;
}

- (BOOL)_shouldWrapArtboardSublayersInGroup:(DESemaphoreArtboardLayer *const)artboardLayer
                                      state:(DESemaphoreReaderState *const)state
{
  // Make sure that there are any sublayers to care about.
  if (artboardLayer.layers.count == 0) {
    return NO;
  }

  // Artboards use the device size for layout, so we have to put a group inside if layout is enabled
  // so that layout will be done with the correct size.
  if (deSemaphoreLayerLayoutEnabled(artboardLayer)) {
    return YES;
  }

  // If sublayer stacking is Last on Top and the artboard we will use does not yet support this, then
  // we need to wrap in a group that does have this port available.
  if (_useScreensForArtboards && !_screensHaveSublayerStackingPort &&
      deSemaphoreLayerSublayerStacking(artboardLayer, state.semaphoreSource) ==
        diamond::engine::SublayerStacking::LastOnTop) {
    return YES;
  }

  return NO;
}

static DESemaphoreFill *deSemaphoreOpaqueMaskFill(void)
{
  DESemaphoreFill *const fill = [DESemaphoreFill new];
  fill.type = kDESemaphoreFillTypeColor;
  fill.color = [[DESemaphoreColor alloc] initWithR:1 g:1 b:1 a:1];
  return fill;
}

static void deSemaphoreMakeMaskBorderOpaque(DESemaphoreBorder *_Nullable const border)
{
  if (!border) {
    return;
  }

  border.type = kDESemaphoreBorderTypeColor;
  border.color = [[DESemaphoreColor alloc] initWithR:1 g:1 b:1 a:1];
  border.gradient = nil;
}

static DESemaphoreLayer *deSemaphoreLayerWithOpaqueMaskAppearance(DESemaphoreLayer *layer)
{
  DESemaphoreLayer *const updated = [layer copy];
  if (!updated) {
    return layer;
  }

  updated.opacity = nil;
  updated.blendMode = nil;
  updated.innerShadows = nil;
  updated.shadows = nil;
  updated.effects = nil;

  if (updated.fill || updated.fills.count > 0) {
    DESemaphoreFill *const fill = deSemaphoreOpaqueMaskFill();
    deSemaphoreLayerReplaceFill(updated, fill);
  }
  deSemaphoreMakeMaskBorderOpaque(updated.border);
  for (DESemaphoreBorder *const border in updated.borders) {
    deSemaphoreMakeMaskBorderOpaque(border);
  }
  if (DESemaphoreTextLayer *const textLayer = DESafeCastToClass(updated, DESemaphoreTextLayer); textLayer.textColor) {
    [textLayer setFillTextColor:[[DESemaphoreColor alloc] initWithR:1 g:1 b:1 a:1]];
  }

  if (DESemaphoreLayersLayer *const container = DESafeCastToClass(updated, DESemaphoreLayersLayer)) {
    NSMutableArray<DESemaphoreLayer *> *const layers = [NSMutableArray new];
    [container.layers forEachWithLayerFunc:^(DESemaphoreLayer *child) {
      [layers addObject:deSemaphoreLayerWithOpaqueMaskAppearance(child)];
    }];
    container.layers = [[DESemaphoreLayerArray alloc] initWithLayers:layers];
  }

  return updated;
}

- (DESemaphoreLayer *)_preprocessLayer:(DESemaphoreLayer *)sublayer state:(DESemaphoreReaderState *)state
{
  if ([sublayer.maskTypeValue isEqualToString:@"outline"]) {
    sublayer = deSemaphoreLayerWithOpaqueMaskAppearance(sublayer);
  }

  // If this is an artboard that needs to use sublayer stacking and the screen does not have
  // a port for this, then we need to wrap the sublayers in a group with the sublayer stacking.
  if (auto *const artboardLayer = DESafeCastToClass(sublayer, DESemaphoreArtboardLayer);
      artboardLayer != nil && [self _shouldWrapArtboardSublayersInGroup:artboardLayer state:state]) {
    // Create the group to wrap the sublayers.
    DESemaphoreGroupLayer *const groupLayer = [DESemaphoreGroupLayer new];
    groupLayer.name = [artboardLayer.name stringByAppendingString:@" Sublayer Wrapper"];
    // Copy layout/frame properties over to the group and remove from artboard.
    groupLayer.frame = [DESemaphoreRect new];
    groupLayer.frame.width = artboardLayer.frame.width;
    groupLayer.frame.height = artboardLayer.frame.height;
    groupLayer.layout = artboardLayer.layout;
    groupLayer.metadata = artboardLayer.metadata;
    deSemaphoreStripLayoutData(artboardLayer);
    // Move the sublayers to the group and make the group the only sublayer.
    groupLayer.layers = artboardLayer.layers;
    artboardLayer.layers = [[DESemaphoreLayerArray alloc] initWithLayers:@[ groupLayer ]];
    sublayer = artboardLayer;
  }

  // Preserve the original node geometry around all paint expansion so backdrop blur has one stable
  // compositing boundary regardless of how its fills are represented.
  sublayer = deSemaphoreLayerWrapBackgroundBlurIfNeeded(sublayer, _backgroundBlurMasksByWrapper);

  // Convert any layers with multiple fills to multiple layers in a group.
  sublayer = deSemaphoreLayerConvertMultipleFills(sublayer, state);

  // Clip image fills to arbitrary vector and ellipse geometry.
  sublayer = deSemaphoreLayerWrapImageFillIfNeeded(sublayer);

  // Convert any crop image fills to a group wrapping an image.
  sublayer = deSemaphoreLayerConvertImageCropFill(sublayer);

  // Keep generated image masks in the authored node coordinate space.
  if (DESemaphoreShapeLayer *shapeLayer = DESafeCastToClass(sublayer, DESemaphoreShapeLayer)) {
    sublayer = deSemaphoreLayerConvertShape(shapeLayer);
  }

  return sublayer;
}

#pragma mark - operation newLayer

- (nullable NSArray<DELayer *> *)addLayers:(DESemaphoreLayerArray *)layers
                                     state:(DESemaphoreReaderState *)state
                                     error:(NSError *_Nullable *_Nonnull)outError
{
  // If in layout in Figma and the sublayer stacking is last on top, then the masks will
  // come after masked layers instead of before. So we will process layers in reverse
  // and then reverse the results in order to process them in the order of masking, but
  // always return in the same order.
  const BOOL reverse = self.source == DESemaphoreSourceFigma && state.inLayout &&
    state.sublayerStacking == diamond::engine::SublayerStacking::LastOnTop;

  // First, preprocess all the sublayers, allowing them to be changed into other sublayers.
  NSMutableArray<DESemaphoreLayer *> *const processedSublayers = [[NSMutableArray alloc] initWithCapacity:layers.count];
  [layers forEachWithLayerFunc:^(DESemaphoreLayer *sublayer) {
    sublayer = [self _preprocessLayer:sublayer state:state];
    if (sublayer) {
      [processedSublayers addObject:sublayer];
    }
  }];

  // Get the processed sublayers in the desired processing order.
  NSArray<DESemaphoreLayer *> *const sublayers =
    reverse ? processedSublayers.reverseObjectEnumerator.allObjects : [processedSublayers copy];

  // Process the sublayers to setup masking and create sublayer hierarchies.
  NSMutableArray<DELayer *> *const sublayerHierarchies = [NSMutableArray new];
  NSError *sublayerError = nil;
  DEIdentifier addToMaskLayerID = DEIdentifierInvalid;
  // We iterate with indices because we have to be able to check the next layer to
  // determine if a mask is valid.
  for (NSUInteger idx = 0; idx < sublayers.count; ++idx) {
    DESemaphoreLayer *const sublayer = sublayers[idx];
    const BOOL sublayerIsMask = [sublayer.mask.val boolValue];

    // If from Figma, then we need to hide the mask layer if it doesn't actually
    // mask anything to match how it looks in Figma.
    if (sublayerIsMask && self.source == DESemaphoreSourceFigma &&
        ( // There is no layer after this to mask.
          idx + 1 >= sublayers.count
          // Next layer is a mask itself.
          || [sublayers[idx + 1].mask.val boolValue]
          // Next layer declares it is not part of the mask.
          || [sublayers[idx + 1].ignoreMask.val boolValue])) {
      // Mark it as not visible to disable the layer.
      sublayer.visible = [[NullableBool alloc] initWithBoolean:NO];
    }

    // Add the sublayer.
    DELayer *const sublayerHierarchy = [self addLayer:sublayer state:state error:&sublayerError];
    // Bail on error or nil (no error, so unsupported layer type).
    if (sublayerError || sublayerHierarchy == nil) {
      break;
    }

    // Stop masking children to current mask, if marked to ignore.
    if ([sublayer.ignoreMask.val boolValue]) {
      addToMaskLayerID = DEIdentifierInvalid;
    }

    if (sublayerIsMask) {
      // If layer has mask enabled, then subsequent layers will be masked to this layer.
      addToMaskLayerID = sublayerHierarchy.identifier;
      state.masksToMaskedLayers[@(addToMaskLayerID)] = [NSMutableArray new];
    } else if (addToMaskLayerID != DEIdentifierInvalid) {
      // If layer does not have mask enabled, but a previous layer did, then mask to that layer.
      [state.masksToMaskedLayers[@(addToMaskLayerID)] addObject:@(sublayerHierarchy.identifier)];
    }

    [sublayerHierarchies addObject:sublayerHierarchy];

    // If this is a mask from Sketch, then the mask is expected to be visible, so we want to insert
    // it inside of itself!
    if (sublayerIsMask && self.source == DESemaphoreSourceSketch) {
      // Rename the layer to indicate what it is.
      DESemaphoreLayer *mutableSublayer = [sublayer copy];
      mutableSublayer.name = [NSString stringWithFormat:@"%@ (Mask Contents)", sublayer.name];

      // Add the masked layer to itself!
      DELayer *maskCopySublayerHierarchy = [self addLayer:mutableSublayer state:state error:&sublayerError];
      if (sublayerError == nil && maskCopySublayerHierarchy != nil) {
        [state.masksToMaskedLayers[@(addToMaskLayerID)] addObject:@(maskCopySublayerHierarchy.identifier)];
        [sublayerHierarchies addObject:maskCopySublayerHierarchy];
      }
    }
  }

  if (sublayerError) {
    if (outError) {
      *outError = sublayerError;
    }
    return nil;
  }

  return reverse ? sublayerHierarchies.reverseObjectEnumerator.allObjects : [sublayerHierarchies copy];
}

- (DELayer *)addLayer:(DESemaphoreLayer *)layer
                state:(DESemaphoreReaderState *)state
                error:(NSError *_Nullable *_Nonnull)outError
{
  DELayer *result = nil;

  BOOL supportsBorder = NO;

  if (DESemaphoreArtboardLayer *artboard = DESafeCastToClass(layer, DESemaphoreArtboardLayer)) {
    // Artboards
    if (_useScreensForArtboards) {
      result = [self addScreenForArtboard:artboard state:state error:outError];
    } else {
      result = [self addLayerAsGroup:artboard isArtboard:YES state:state error:outError];
      supportsBorder = YES;
    }
  } else if (DESafeCastToClass(layer, DESemaphoreGroupLayer)) {
    // Groups
    result = [self addLayerAsGroup:layer isArtboard:NO state:state error:outError];
    supportsBorder = YES;
  } else if ((DESafeCastToClass(layer, DESemaphoreRectangleLayer) && [layer.fill.type isEqualToString:@"image"]) ||
             deSemaphoreLayerIsCircleImage(DESafeCastToClass(layer, DESemaphoreEllipseLayer))) {
    if (layer.gradientFill && [layer.gradientFill.type isEqualToString:kDESemaphoreFillTypeGradient] &&
        layer.gradientFill.gradient) {
      // Copy gradient border data to border/borders for native rendering.
      if (layer.gradientBorder) {
        layer.border = layer.gradientBorder;
      }
      if (layer.gradientBorders) {
        layer.borders = layer.gradientBorders;
      }

      if ([layer.gradientLayerType isEqualToString:kDESemaphoreLayerTypeEllipse]) {
        DESemaphoreEllipseLayer *ellipse =
          DESafeCastToClass([DESemaphoreEllipseLayer fromLayer:layer], DESemaphoreEllipseLayer);
        if (ellipse) {
          result = [self addOvalLayer:ellipse state:state error:outError];
        } else {
          result = [self addImageLayer:layer state:state error:outError];
        }
      } else if (DESemaphoreRectangleLayer *rectLayer = DESafeCastToClass(layer, DESemaphoreRectangleLayer)) {
        result = [self addRectangleLayer:rectLayer state:state error:outError];
      } else {
        result = [self addImageLayer:layer state:state error:outError];
      }
    } else {
      // Fallback: treat as image layer (backwards compatible path).
      result = [self addImageLayer:layer state:state error:outError];
    }
    supportsBorder = YES;
  } else if (DESemaphoreRectangleLayer *rectLayer = DESafeCastToClass(layer, DESemaphoreRectangleLayer)) {
    // Rectangles
    result = [self addRectangleLayer:rectLayer state:state error:outError];
    supportsBorder = YES;
  } else if (DESemaphoreTextLayer *text = DESafeCastToClass(layer, DESemaphoreTextLayer)) {
    // Text
    result = [self addTextLayer:text state:state error:outError];
  } else if (DESemaphoreShapeLayer *shape = DESafeCastToClass(layer, DESemaphoreShapeLayer)) {
    // Shape
    result = [self addShapeLayer:shape state:state error:outError];
    supportsBorder = YES;
  } else if (DESemaphoreEllipseLayer *ellipse = DESafeCastToClass(layer, DESemaphoreEllipseLayer)) {
    // Ellipse are Oval Layers.
    result = [self addOvalLayer:ellipse state:state error:outError];
    supportsBorder = YES;
  } else {
    // This is actually impossible since DESemaphoreLayerType limits the options to everything covered.
    // Just doesn't translate well to objc from swift
  }

  if (!supportsBorder && layer.border != nil) {
    DESemaphoreAddWarning([NSError semaphoreWarningForUnsupportedBorderForLayerType:layer.className]);
  }

  if (layer.innerShadows != nil && layer.innerShadows.count != 0) {
    DESemaphoreAddWarning([NSError semaphoreWarningForInnerShadowsOnLayerType:layer.className]);
  }

  NSMutableArray<DEPatchInstance *> *const layerEffectPatches = [NSMutableArray new];
  if (layer != nil && layer.effects && layer.effects.count != 0) {
    for (DESemaphoreEffect *effect in layer.effects) {
      if (effect.visible != nil && ![effect.visible.val boolValue]) {
        continue;
      }
      if ([effect.type isEqualToString:@"LAYER_BLUR"] && result != nil && result.identifier) {
        DEPatchInstance *const layerEffectPatch = [self createBlurEffectPatchForEffect:effect
                                                                                 state:state
                                                                              outError:outError];
        if (layerEffectPatch) {
          [layerEffectPatches addObject:layerEffectPatch];
        }
      } else if ([effect.type isEqualToString:@"BACKGROUND_BLUR"] && result != nil && result.identifier) {
        result = [self createBackgroundBlurForLayer:result
                                              layer:layer
                                               name:layer.name
                                             effect:effect
                                              state:state
                                           outError:outError];
      }
    }
  }

  if (result != nil && result.identifier && [layer.maskTypeValue isEqualToString:@"luminance"]) {
    DEPatchInstance *const layerEffectPatch =
      [self createLayerEffectPatchWithPrototype:DEPatchPrototypeLuminanceToAlphaLayerEffect
                                          state:state
                                       outError:outError];
    if (layerEffectPatch) {
      [layerEffectPatches insertObject:layerEffectPatch atIndex:0];
    }
  }

  if (result != nil && result.identifier && layerEffectPatches.count > 0) {
    [self connectLayerEffectPatches:layerEffectPatches toLayerPatchID:result.identifier state:state outError:outError];
  }

  return result;
}

- (DELayer *)createBackgroundBlurForLayer:(DELayer *)result
                                    layer:(DESemaphoreLayer *)layer
                                     name:(NSString *)layerName
                                   effect:(DESemaphoreEffect *)effect
                                    state:(DESemaphoreReaderState *)state
                                 outError:(NSError *_Nullable *_Nonnull)outError
{
  NSMutableArray<DELayer *> *const updatedSublayers =
    result.sublayers ? [result.sublayers mutableCopy] : [NSMutableArray new];
  // Keep the generated blur behind authored content after the container applies its stacking direction.
  const BOOL insertBlurAtEnd =
    deSemaphoreLayerSublayerStacking(layer, state.semaphoreSource) == diamond::engine::SublayerStacking::LastOnTop;
  NSUInteger blurIndex = insertBlurAtEnd ? updatedSublayers.count : 0;
  NSMutableArray<NSNumber *> *maskedLayerIDs = nil;
  DESemaphoreGroupLayer *const wrapper = DESafeCastToClass(layer, DESemaphoreGroupLayer);
  DESemaphoreLayer *const maskSourceLayer = wrapper ? [_backgroundBlurMasksByWrapper objectForKey:wrapper] : nil;
  if (maskSourceLayer) {
    const NSUInteger maskIndex = [[wrapper.layers val] indexOfObjectIdenticalTo:maskSourceLayer];
    if (maskIndex == NSNotFound || maskIndex >= updatedSublayers.count) {
      DEReportMustFix(@"Failed to locate the background blur mask in Semaphore Reader");
      return result;
    }
    const DEIdentifier maskIdentifier = updatedSublayers[maskIndex].identifier;
    maskedLayerIDs = state.masksToMaskedLayers[@(maskIdentifier)];
    if (!maskedLayerIDs) {
      DEReportMustFix(@"Failed to find masked layers for background blur in Semaphore Reader");
      return result;
    }
    if (!insertBlurAtEnd) {
      blurIndex = maskIndex + 1;
    }
  }

  const BOOL isProgressive =
    [effect.type isEqualToString:@"BACKGROUND_BLUR"] && [effect.blurType isEqualToString:@"PROGRESSIVE"];
  DELibraryInstance libraryInstance =
    [self patchWithPrototype:isProgressive ? kDEBackgroundEffectLayerPatchKind : kDEBlurEffectLayerPatchKind
                       state:state
                       error:outError];
  DEPatchInstance *blurPatch = libraryInstance.instance;
  if (!blurPatch) {
    return result;
  }
  NSString *blurLayerName = layerName ? [layerName stringByAppendingString:@" Background Blur"] : @"Background Blur";
  blurPatch = [blurPatch modelByChangingName:blurLayerName];
  [state.patches addObject:blurPatch];
  if (DEExternalComponent *const component = DESafeCastToClass(libraryInstance.main, DEExternalComponent)) {
    state.insertedExternalComponentMains[libraryInstance.main.prototype] = component;
  }
  if (isProgressive) {
    DEPatchInstance *const effectPatch = [self createBlurEffectPatchForEffect:effect state:state outError:outError];
    if (!effectPatch ||
        ![self connectLayerEffectPatches:@[ effectPatch ]
                          toLayerPatchID:blurPatch.identifier
                                   state:state
                                outError:outError]) {
      return result;
    }
  }

  DEPortModel *radius = [blurPatch findInputPortWithTag:DELayerPortTag::BlurRadius];
  if (radius && effect.radius != nil && effect.radius.val != nil) {
    state.values[@(radius.identifier)] =
      [DEValue valueWithFloat:deSemaphoreBlurRadiusFromFigmaRadius([effect.radius.val floatValue])];
  }

  DEPortModel *saturation = [blurPatch findInputPortWithTag:DELayerPortTag::BlurSaturation];
  if (saturation) {
    state.values[@(saturation.identifier)] = [DEValue valueWithFloat:1];
  }

  DELayer *blurLayerHierarchy = [DELayer modelWithIdentifier:blurPatch.identifier sublayers:@[] maskedLayers:@[]];
  if (maskedLayerIDs) {
    const NSUInteger maskedBlurIndex = insertBlurAtEnd ? maskedLayerIDs.count : 0;
    [maskedLayerIDs insertObject:@(blurPatch.identifier) atIndex:maskedBlurIndex];
  }
  [updatedSublayers insertObject:blurLayerHierarchy atIndex:blurIndex];

  return [result modelWithSublayers:[updatedSublayers copy]];
}

- (nullable DEPatchInstance *)createLayerEffectPatchWithPrototype:(NSString *)prototype
                                                            state:(DESemaphoreReaderState *)state
                                                         outError:(NSError *_Nullable *_Nonnull)outError
{
  DEPatchInstance *const effectPatch = [self patchWithPrototype:prototype state:state error:outError].instance;
  if (!effectPatch) {
    DEReportMustFix(@"Failed to create layer effect patch in Semaphore Reader");
    return nil;
  }
  [state.patches addObject:effectPatch];
  return effectPatch;
}

- (nullable DEPatchInstance *)createBlurEffectPatchForEffect:(DESemaphoreEffect *)effect
                                                       state:(DESemaphoreReaderState *)state
                                                    outError:(NSError *_Nullable *_Nonnull)outError
{
  const BOOL isProgressive =
    [effect.type isEqualToString:@"BACKGROUND_BLUR"] && [effect.blurType isEqualToString:@"PROGRESSIVE"];
  DEProspectiveResource *maskResource = nil;
  if (isProgressive) {
    maskResource = [self _prospectiveImageResourceForImageLayer:effect.maskImage
                                                    contextPath:@"effects.maskImage"
                                              withScalingFactor:nil
                                                          error:outError];
    if (!maskResource) {
      return nil;
    }
  }
  DEPatchInstance *const blurPatch = [self
    createLayerEffectPatchWithPrototype:isProgressive ? kDEVariableBlurEffectPatchKind : DEPatchPrototypeBlurLayerEffect
                                  state:state
                               outError:outError];
  if (!blurPatch) {
    return nil;
  }

  DEPortModel *const radiusPort = [blurPatch findInputPortWithTag:DEBlurEffectRadiusPort];
  if (radiusPort && effect.radius.val != nil) {
    const DEFloat radius =
      deSemaphoreBlurRadiusFromFigmaRadius([effect.radius.val floatValue]) / (isProgressive ? 2.0 : 1.0);
    state.values[@(radiusPort.identifier)] = [DEValue valueWithFloat:radius];
  }
  if (isProgressive) {
    DEPortModel *const maskPort = [blurPatch findInputPortWithTag:DEVariableBlurEffectMaskImagePort];
    DEPortModel *const ditherPort = [blurPatch findInputPortWithTag:DEVariableBlurEffectDitherPort];
    DEPortModel *const normalizePort =
      [blurPatch findInputPortWithTag:DEVariableBlurEffectNormalizeTransparentEdgesPort];
    if (!maskPort || !ditherPort || !normalizePort) {
      DEReportMustFix(@"Failed to find progressive blur inputs in Semaphore Reader");
      return nil;
    }
    state.values[@(maskPort.identifier)] = [DEValue valueWithImage:maskResource.opaque];
    state.values[@(ditherPort.identifier)] = [DEValue valueWithBool:YES];
    state.values[@(normalizePort.identifier)] = [DEValue valueWithBool:YES];
  }
  return blurPatch;
}

- (BOOL)connectLayerEffectPatches:(NSArray<DEPatchInstance *> *)effectPatches
                   toLayerPatchID:(DEIdentifier)layerPatchID
                            state:(DESemaphoreReaderState *)state
                         outError:(NSError *_Nullable *_Nonnull)outError
{
  DEPatchInstance *const layerPatch =
    [state.patches filteredArrayUsingPredicate:[NSPredicate predicateWithBlock:^BOOL(DEPatchInstance *model,
                                                                                     NSDictionary *bindings) {
                     return model.identifier == layerPatchID;
                   }]]
      .firstObject;
  if (!layerPatch) {
    DEReportMustFix(@"Failed to find the layer patch in Semaphore Reader");
    return NO;
  }

  DEPatchInstance * (^positionPatch)(DEPatchInstance *, CGPoint) =
    ^DEPatchInstance *(DEPatchInstance *patch, CGPoint position) {
      const NSUInteger stateIndex = [state.patches indexOfObjectIdenticalTo:patch];
      DEPatchInstance *const positionedPatch = [patch modelWithPosition:position];
      if (stateIndex != NSNotFound) {
        state.patches[stateIndex] = positionedPatch;
      }
      return positionedPatch;
    };

  const CGPoint layerPosition = layerPatch.editorData.position;
  const CGFloat sourceX = layerPosition.x - effectPatches.count * kDESemaphoreLayerEffectHorizontalSpacing;
  CGFloat graphY = layerPosition.y;
  for (DEPatchInstance *const existingPatch in state.patches) {
    if (existingPatch.type == DEPatchTypeLayer ||
        [effectPatches indexOfObjectIdenticalTo:existingPatch] != NSNotFound) {
      continue;
    }
    const CGPoint existingPosition = existingPatch.editorData.position;
    if (existingPosition.x >= sourceX && existingPosition.x <= layerPosition.x) {
      graphY = std::max(graphY, existingPosition.y + kDESemaphoreLayerEffectGraphVerticalSpacing);
    }
  }
  const CGFloat firstEffectY = graphY;

  NSMutableArray<DEPatchInstance *> *const positionedEffectPatches =
    [[NSMutableArray alloc] initWithCapacity:effectPatches.count];
  [effectPatches enumerateObjectsUsingBlock:^(DEPatchInstance *effectPatch, NSUInteger idx, BOOL *stop) {
    const CGPoint position = CGPointMake(sourceX, firstEffectY + idx * kDESemaphoreLayerEffectVerticalSpacing);
    [positionedEffectPatches addObject:positionPatch(effectPatch, position)];
  }];

  DEPatchInstance *outputPatch = positionedEffectPatches.firstObject;
  const CGFloat outputY = outputPatch.editorData.position.y;
  for (NSUInteger idx = 1; idx < positionedEffectPatches.count; ++idx) {
    DEPatchInstance *const nextEffectPatch = positionedEffectPatches[idx];
    DEPatchInstance *combinerPatch = [self createLayerEffectPatchWithPrototype:DEPatchPrototypeLayerEffectCombiner
                                                                         state:state
                                                                      outError:outError];
    if (!combinerPatch) {
      return NO;
    }

    const CGFloat combinerX =
      layerPosition.x - (positionedEffectPatches.count - idx) * kDESemaphoreLayerEffectHorizontalSpacing;
    combinerPatch = positionPatch(combinerPatch, CGPointMake(combinerX, outputY));

    DEPortModel *const firstInput = combinerPatch.inputs.firstObject;
    DEPortModel *const secondInput = combinerPatch.inputs.count > 1 ? combinerPatch.inputs[1] : nil;
    DEPortModel *const firstOutput = [outputPatch findOutputPortWithTag:DELayerEffectOutput];
    DEPortModel *const secondOutput = [nextEffectPatch findOutputPortWithTag:DELayerEffectOutput];
    if (!firstInput || !secondInput || !firstOutput || !secondOutput) {
      DEReportMustFix(@"Failed to combine layer effects in Semaphore Reader");
      return NO;
    }

    [state.connections addObject:[DEConnectionModel modelWithFromPortIdentifier:firstOutput.identifier
                                                              ofPatchIdentifier:outputPatch.identifier
                                                               toPortIdentifier:firstInput.identifier
                                                              ofPatchIdentifier:combinerPatch.identifier]];
    [state.connections addObject:[DEConnectionModel modelWithFromPortIdentifier:secondOutput.identifier
                                                              ofPatchIdentifier:nextEffectPatch.identifier
                                                               toPortIdentifier:secondInput.identifier
                                                              ofPatchIdentifier:combinerPatch.identifier]];
    outputPatch = combinerPatch;
  }

  DEPortModel *const layerEffectsInputPort = [layerPatch findInputPortWithTag:DELayerEffectInputPort];
  DEPortModel *const effectOutputPort = [outputPatch findOutputPortWithTag:DELayerEffectOutput];
  if (!layerEffectsInputPort || !effectOutputPort) {
    DEReportMustFix(@"Failed to connect layer effects in Semaphore Reader");
    return NO;
  }

  const CGPoint bindingPosition = CGPointMake(layerPosition.x, outputY);
  DEBuiltinInstance *const bindingPatch = [DEBuiltinInstance bindingPatchModelBasedOffPort:layerEffectsInputPort
                                                                                vectorPort:nil
                                                                              onLayerPatch:layerPatch
                                                                                 component:NSNotFound
                                                                                  position:bindingPosition];
  [state.patches addObject:bindingPatch];
  [state.connections addObject:[DEConnectionModel modelWithFromPortIdentifier:effectOutputPort.identifier
                                                            ofPatchIdentifier:outputPatch.identifier
                                                             toPortIdentifier:bindingPatch.inputs.firstObject.identifier
                                                            ofPatchIdentifier:bindingPatch.identifier]];
  [state.connections
    addObject:[DEConnectionModel modelWithFromPortIdentifier:bindingPatch.outputs.firstObject.identifier
                                           ofPatchIdentifier:bindingPatch.identifier
                                            toPortIdentifier:layerEffectsInputPort.identifier
                                           ofPatchIdentifier:layerPatch.identifier]];
  return YES;
}

- (DELayer *)addScreenForArtboard:(DESemaphoreArtboardLayer *)layer
                            state:(DESemaphoreReaderState *)state
                            error:(NSError *_Nullable *_Nonnull)outError
{
  // Setup Patch
  DELibraryInstance libraryInstance = [self patchWithPrototype:DEPatchPrototypeScreenForPlatform(_device.platform)
                                                         state:state
                                                         error:outError];
  DEPatchInstance *patch = libraryInstance.instance;
  if (!patch) {
    return nil;
  }
  NSString *name = layer.name != nil ? layer.name : @"Artboard";
  patch = [patch modelByChangingName:name];

  if (DEExternalComponent *ec = DESafeCastToClass(libraryInstance.main, DEExternalComponent)) {
    state.insertedExternalComponentMains[libraryInstance.main.prototype] = ec;
  }

  // Set Port Values
  if (!deSemaphoreSetLayerPortValues(
        layer,
        patch,
        state,
        _source,
        outError,
        {
          // Do not set position of Artboards so they all show up on device.
          {DESemaphoreSetPortEnable},
          {DESemaphoreSetPortBackgroundColor, DESemaphoreSetOptional, DESemaphoreSetPortContextArtboard},
          {DESemaphoreSetPortMacroLayoutContainer},
          {DESemaphoreSetPortScreenStartState}, // We will default all screens to presented
        })) {
    return nil;
  }

  // Grab size to pass to children; no need to check for ports/values since required above.
  DEPortModel *sizePort = [patch findInputPortWithTag:DELayerPortTag::Size];
  DEValue *size = state.values[@(sizePort.identifier)];

  // Build up the sublayers
  const BOOL inLayout = deSemaphoreLayerLayoutEnabled(layer);
  const auto sublayerStacking = deSemaphoreLayerSublayerStacking(layer, state.semaphoreSource);
  DESemaphoreReaderState *childState = [state childStateWithParentSize:size
                                                              inLayout:inLayout
                                                      sublayerStacking:sublayerStacking];
  NSArray<DELayer *> *sublayerHierarchies = [self addLayers:layer.layers state:childState error:outError];

  // Create the canvas metadata for this artboard.
  CGRect artboardFrame = [layer.frame toCGRect];

  DECanvasEditorData *canvasEditorData = [[DECanvasEditorData alloc] initWithIdentifier:DEIdentifierCreate()
                                                                               position:artboardFrame.origin
                                                                          resizableSize:artboardFrame.size];

  DEPatchEditorData *ed = [[DEPatchEditorData emptyRootEditorData] withCanvasEditorData:canvasEditorData];
  patch = [patch modelByApplyingEditorData:ed];
  [state.patches addObject:patch];

  // Return
  return deSemaphoreLayerHierarchyWithSublayers(patch, sublayerHierarchies);
}

// MUST BE DESemaphoreGroupLayer or DESemaphoreArtboardLayer
- (DELayer *)addLayerAsGroup:(DESemaphoreLayer *)layer
                  isArtboard:(BOOL)isArtboard
                       state:(DESemaphoreReaderState *)state
                       error:(NSError *_Nullable *_Nonnull)outError
{
  DESemaphoreArtboardLayer *artboard = DESafeCastToClass(layer, DESemaphoreArtboardLayer);
  DESemaphoreGroupLayer *group = DESafeCastToClass(layer, DESemaphoreGroupLayer);
  if (isArtboard) {
    DEReportMustFixIfNil(artboard, @"Artboard cast cannot be nil if isArtboard is true");
  } else {
    DEReportMustFixIfNil(group, @"Group cast cannot be nil if isArtboard is false");
  }

  // Setup Patch
  DEPatchInstance *patch = [self patchWithPrototype:DEPatchPrototypeLayerGroup state:state error:outError].instance;
  if (!patch) {
    return nil;
  }
  patch = [patch modelByChangingName:layer.name];
  [state.patches addObject:patch];

  // Set Port Values
  const BOOL supportsNativeBackgroundFill = isArtboard || _majorVersion > 10;
  std::vector<DESemaphoreSetPortConfig> setPortConfigs;
  if (isArtboard) {
    setPortConfigs = {
      // Do not set position of Artboards so they all show up on device.
      {DESemaphoreSetPortSize, DESemaphoreSetRequired},
      {DESemaphoreSetPortAnchor},
      {DESemaphoreSetPortEnable},
      {DESemaphoreSetPortMasksToBounds},
      {DESemaphoreSetPortMacroShadow},
      {DESemaphoreSetPortMacroBorder},
      {DESemaphoreSetPortCornerRadius},
      {DESemaphoreSetPortCornerSmoothing},
      {DESemaphoreSetPortBackgroundColor},
      {DESemaphoreSetPortMacroLayoutContainer},
    };
  } else {
    setPortConfigs = {
      {DESemaphoreSetPortPosition, DESemaphoreSetRequired},
      {DESemaphoreSetPortSize, DESemaphoreSetRequired},
      {DESemaphoreSetPortAnchor},
      {DESemaphoreSetPortEnable},
      {DESemaphoreSetPortOpacity},
      {DESemaphoreSetPortBlendMode},
      {DESemaphoreSetPortRotation},
      {DESemaphoreSetPortMasksToBounds},
      {DESemaphoreSetPortMacroShadow},
      {DESemaphoreSetPortMacroBorder},
      {DESemaphoreSetPortCornerRadius},
      {DESemaphoreSetPortCornerSmoothing},
      {DESemaphoreSetPortMacroLayoutContainer},
      {DESemaphoreSetPortMacroLayoutChild},
    };
    // Background colors on groups was buggy before version 11, so ignore below that version.
    if (supportsNativeBackgroundFill) {
      setPortConfigs.push_back({DESemaphoreSetPortBackgroundColor});
    }
  }
  if (!deSemaphoreSetLayerPortValues(layer, patch, state, self.source, outError, setPortConfigs)) {
    return nil;
  }

  // Grab size to pass to children; no need to check for ports/values since required above.
  DEPortModel *sizePort = [patch findInputPortWithTag:DELayerPortTag::Size];
  DEValue *size = state.values[@(sizePort.identifier)];

  // We need to tell children whether we are in layout so that we can know whether to apply
  // position or other values that have different meaning when in layout.
  const BOOL inLayout = deSemaphoreLayerLayoutEnabled(layer);
  const auto sublayerStacking = deSemaphoreLayerSublayerStacking(layer, state.semaphoreSource);
  DESemaphoreReaderState *childState = [state childStateWithParentSize:size
                                                              inLayout:inLayout
                                                      sublayerStacking:sublayerStacking];

  DESemaphoreLayerArray *sublayers = isArtboard ? artboard.layers : group.layers;

  // Create a bounds layer only for fills the container's Background port cannot render.
  // Colors and gradients render natively; image and unsupported fills still need a sublayer.
  if (deSemaphoreFillRequiresContainerBoundsLayer(layer.fill, supportsNativeBackgroundFill)) {
    DESemaphoreLayer *boundsLayer = [self _boundsDataForContainerData:layer];

    if (nil == boundsLayer) {
      DEReportMustFix(@"boundsLayer should not be nil, this likely is a problem in copy in DESemaphoreTypes %@", layer);
    } else {
      NSArray<DESemaphoreLayer *> *layers;
      if (sublayers.count == 0) {
        layers = @[ boundsLayer ];
      } else if (childState.sublayerStacking == diamond::engine::SublayerStacking::FirstOnTop) {
        layers = [@[ boundsLayer ] arrayByAddingObjectsFromArray:[sublayers val]]; // bottom to top
      } else {
        layers = [[sublayers val] arrayByAddingObjectsFromArray:@[ boundsLayer ]]; // top to bottom
      }
      sublayers = [[DESemaphoreLayerArray alloc] initWithLayers:layers];
    }
  }

  NSArray<DELayer *> *sublayerHierarchies = [self addLayers:sublayers state:childState error:outError];

  // Return
  return deSemaphoreLayerHierarchyWithSublayers(patch, sublayerHierarchies);
}

// Takes the layer and strips it down to just the information needed to
// render the fill as a rectangle layer that fills the container.
- (nullable DESemaphoreLayer *)_boundsDataForContainerData:(DESemaphoreLayer *)layer
{
  DESemaphoreLayer *boundsLayer = deSemaphoreResetPositionData(layer);

  if (nil == boundsLayer) {
    return nil;
  }

  // Change to a rectangle just for rendering fill

  boundsLayer = [DESemaphoreRectangleLayer fromLayer:boundsLayer];

  // Rename
  boundsLayer.name = NSLocalizedString(@"Bounds", @"");

  // Remove all sublayers
  if (DESemaphoreArtboardLayer *artboard = DESafeCastToClass(boundsLayer, DESemaphoreArtboardLayer)) {
    artboard.layers = nil;
  } else if (DESemaphoreGroupLayer *group = DESafeCastToClass(boundsLayer, DESemaphoreGroupLayer)) {
    group.layers = nil;
  }

  return boundsLayer;
}

static void deSemaphoreResetFramePosition(DESemaphoreLayer *const layer)
{
  layer.frame.x = 0;
  layer.frame.y = 0;
}

/// Removes the layout information from a layer.
static void deSemaphoreStripLayoutData(DESemaphoreLayer *const layer)
{
  // Remove metadata
  layer.metadata = nil;

  // Make layout absolutely positioned and remove everything else
  layer.layout = [DESemaphoreLayout new];
  layer.layout.position = kDESemaphoreLayoutPositionAbsolute;
};

// Removes layout and position information so the layer is the same size
// but positioned at 0,0 and not in layout. Used for special layers, like
// backgrounds or multiple fills.
static DESemaphoreLayer *_Nullable deSemaphoreResetPositionData(DESemaphoreLayer *sublayer)
{
  DESemaphoreLayer *const updated = [sublayer copy];
  deSemaphoreResetFramePosition(updated);
  deSemaphoreStripLayoutData(updated);
  return updated;
}

- (nullable DELayer *)addImageLayer:(DESemaphoreLayer *)layer
                              state:(DESemaphoreReaderState *)state
                              error:(NSError *_Nullable *_Nonnull)outError
{
  // Glyphs contain the full quality image with color tinting information in the metadata, so if we
  // want to get this data, we need to reference it differently than normal images. Check for the
  // presence of this data and use custom logic if it exists.
  DESemaphoreGlyph *glyphMetadata = layer.metadata.glyph;

  if (glyphMetadata == nil) {
    return [self addNormalImageLayer:layer state:state error:outError];
  } else {
    return [self addGlyphImageLayer:layer state:state error:outError];
  }
}

- (nullable DELayer *)addGlyphImageLayer:(DESemaphoreLayer *)layer
                                   state:(DESemaphoreReaderState *)state
                                   error:(NSError *_Nullable *_Nonnull)outError
{
  // Grab Image Data
  DEProspectiveResource *prospectiveImageResource =
    [self _prospectiveImageResourceForImageLayer:layer.metadata.glyph.image
                                     contextPath:@"metadata.glyph.image"
                               withScalingFactor:nil
                                           error:outError];
  if (!prospectiveImageResource) {
    return nil;
  }

  // Setup Image
  DEPatchInstance *image = [self patchWithPrototype:DEPatchPrototypeImageLayer state:state error:outError].instance;
  if (!image) {
    return nil;
  }

  DESemaphoreColor *colorFill = layer.metadata.glyph.fill.color;

  if (colorFill == nil) {
    // No color fill, so just return an image layer.

    // Set Port Values
    if (!deSemaphoreSetLayerPortValues(layer,
                                       image,
                                       state,
                                       _source,
                                       outError,
                                       {
                                         {DESemaphoreSetPortPosition, DESemaphoreSetRequired},
                                         {DESemaphoreSetPortSize, DESemaphoreSetRequired},
                                         {DESemaphoreSetPortImage,
                                          DESemaphoreSetOptional,
                                          DESemaphoreSetPortContextNone,
                                          @(prospectiveImageResource.opaque)},
                                         {DESemaphoreSetPortEnable},
                                         {DESemaphoreSetPortAnchor},
                                         {DESemaphoreSetPortRotation},
                                         {DESemaphoreSetPortOpacity},
                                         {DESemaphoreSetPortBlendMode},
                                         {DESemaphoreSetPortMacroBorder},
                                         {DESemaphoreSetPortMacroShadow},
                                         {DESemaphoreSetPortMacroLayoutChild},
                                       })) {
      return nil;
    }

    // Finish image
    image = [image modelByChangingName:layer.name];
    [state.patches addObject:image];

    // Return
    return deSemaphoreLayerHierarchy(image);
  } else {
    // Color fill, so wrap in a group and add color fill to image mask.

    if (!deSemaphoreSetLayerPortValues(layer,
                                       image,
                                       state,
                                       _source,
                                       outError,
                                       {
                                         {DESemaphoreSetPortSize, DESemaphoreSetRequired},
                                         {DESemaphoreSetPortImage,
                                          DESemaphoreSetOptional,
                                          DESemaphoreSetPortContextNone,
                                          @(prospectiveImageResource.opaque)},
                                         {DESemaphoreSetPortEnable,
                                          DESemaphoreSetOptional,
                                          DESemaphoreSetPortContextNone,
                                          @YES}, // Group will be enabled/disabled
                                         {DESemaphoreSetPortAnchor},
                                       })) {
      return nil;
    }

    // Finish image
    image = [image modelByChangingName:[layer.name stringByAppendingString:@" Image"]];
    [state.patches addObject:image];

    // Setup Color Fill
    DEPatchInstance *color = [self patchWithPrototype:DEPatchPrototypeColorFill state:state error:outError].instance;
    if (!color) {
      return nil;
    }
    color = [color modelByChangingName:[layer.name stringByAppendingString:@" Tint"]];
    [state.patches addObject:color];

    // Set Color Fill Port Values
    if (!deSemaphoreSetLayerPortValues(layer,
                                       color,
                                       state,
                                       _source,
                                       outError,
                                       {
                                         {
                                           DESemaphoreSetPortBackgroundColor,
                                           DESemaphoreSetRequired,
                                           DESemaphoreSetPortContextNone,
                                           layer.metadata.glyph.fill.color,
                                         },
                                       })) {
      return nil;
    }

    // Setup Group
    DEPatchInstance *group = [self patchWithPrototype:DEPatchPrototypeLayerGroup state:state error:outError].instance;
    if (!group) {
      return nil;
    }
    group = [group modelByChangingName:layer.name];
    [state.patches addObject:group];

    // Set Group Port Values
    if (!deSemaphoreSetLayerPortValues(layer,
                                       group,
                                       state,
                                       _source,
                                       outError,
                                       {
                                         {DESemaphoreSetPortPosition, DESemaphoreSetRequired},
                                         {DESemaphoreSetPortSize, DESemaphoreSetRequired},
                                         {DESemaphoreSetPortEnable},
                                         {DESemaphoreSetPortAnchor},
                                         {DESemaphoreSetPortRotation},
                                         {DESemaphoreSetPortOpacity},
                                         {DESemaphoreSetPortBlendMode},
                                         {DESemaphoreSetPortMacroShadow},
                                         {DESemaphoreSetPortMacroBorder},
                                         {DESemaphoreSetPortMacroLayoutChild},
                                       })) {
      return nil;
    }

    // Add color fill to image mask
    state.masksToMaskedLayers[@(image.identifier)] = [NSMutableArray arrayWithObject:@(color.identifier)];

    // Return
    return deSemaphoreLayerHierarchyWithSublayers(
      group, @[ deSemaphoreLayerHierarchy(image), deSemaphoreLayerHierarchy(color) ]);
  }
}

- (nullable DELayer *)addNormalImageLayer:(DESemaphoreLayer *)layer
                                    state:(DESemaphoreReaderState *)state
                                    error:(NSError *_Nullable *_Nonnull)outError
{
  // Check if this is a tiled image from Figma that is scaled at something other than 100%. If so, then
  // we need to pass along the scale so that we can create a scaled image to use, because we do not
  // have a scaling property for tiling. Otherwise, we will pass along nil to indicate no scaling needed.
  NSNumber *scalingFactor = nil;
  if (self.source == DESemaphoreSourceFigma && [layer.fill.type isEqualToString:kDESemaphoreFillTypeImage] &&
      [layer.fill.behavior isEqualToString:kDESemaphoreFillBehaviorTile]) {
    // We need to scale based on the scaling factor and the ratio of our device scale to the source scale.
    const CGFloat fillScalingFactor =
      [(layer.fill.scalingFactor.val ?: @1) floatValue] * (_device.screenScale / _sourceScale);
    if (!diamond::math::FloatsEqual(fillScalingFactor, 1)) {
      scalingFactor = @(fillScalingFactor);
    }
  }

  // Grab Image Data
  DEProspectiveResource *prospectiveImageResource = [self _prospectiveImageResourceForImageLayer:layer.fill.image
                                                                                     contextPath:@"fill.image"
                                                                               withScalingFactor:scalingFactor
                                                                                           error:outError];
  if (!prospectiveImageResource) {
    return nil;
  }

  // If this layer is actually a circle, we can simulate that by rounding the corners. Only works for
  // perfect circles because we can only set one corner radius and thus cannot make ovals this way.
  DESemaphoreEllipseLayer *ellipse = DESafeCastToClass(layer, DESemaphoreEllipseLayer);
  if (ellipse && deSemaphoreLayerIsCircleImage(ellipse)) {
    DESemaphoreRectangleLayer *const rectangle = [DESemaphoreRectangleLayer fromEllipse:ellipse];
    if (!rectangle) {
      return nil;
    }
    layer = rectangle;
  }

  // Setup Patch
  DEPatchInstance *patch = [self patchWithPrototype:DEPatchPrototypeImageLayer state:state error:outError].instance;
  if (!patch) {
    return nil;
  }
  patch = [patch modelByChangingName:layer.name];
  [state.patches addObject:patch];

  // Set Port Values
  if (!deSemaphoreSetLayerPortValues(layer,
                                     patch,
                                     state,
                                     _source,
                                     outError,
                                     {
                                       {DESemaphoreSetPortPosition, DESemaphoreSetRequired},
                                       {DESemaphoreSetPortSize, DESemaphoreSetRequired},
                                       {DESemaphoreSetPortImage,
                                        DESemaphoreSetOptional,
                                        DESemaphoreSetPortContextNone,
                                        @(prospectiveImageResource.opaque)},
                                       {DESemaphoreSetPortContentMode},
                                       {DESemaphoreSetPortEnable},
                                       {DESemaphoreSetPortAnchor},
                                       {DESemaphoreSetPortRotation},
                                       {DESemaphoreSetPortOpacity},
                                       {DESemaphoreSetPortBlendMode},
                                       {DESemaphoreSetPortMacroShadow},
                                       {DESemaphoreSetPortMacroBorder},
                                       {DESemaphoreSetPortCornerRadius},
                                       {DESemaphoreSetPortCornerSmoothing},
                                       {DESemaphoreSetPortMacroLayoutChild},
                                     })) {
    return nil;
  }

  // Return
  return deSemaphoreLayerHierarchy(patch);
}

- (nullable DEProspectiveResource *)_prospectiveImageResourceForImageLayer:(nullable NullableInt *)imageNumber
                                                               contextPath:(NSString *)path
                                                         withScalingFactor:(nullable NSNumber *)scalingFactorNumber
                                                                     error:(NSError *_Nullable *_Nonnull)outError
{
  if (imageNumber == nil) {
    if (outError) {
      *outError = [NSError semaphoreErrorMissingLayerKeyPath:path];
    }
    return nil;
  }

  NSString *const imageIdentifier = deSemaphoreReadImageIdentifier(imageNumber, outError);
  if (imageIdentifier == nil) {
    return nil;
  }

  // If this image is an empty image port value, we will just return nil which will set it
  // to zero everywhere and not try to load it.
  if ([_emptyImageResources containsObject:imageIdentifier]) {
    return nil;
  }

  DEProspectiveResource *result = _prospectiveImageResources[imageIdentifier];
  if (result == nil) {
    if (outError) {
      *outError = [NSError semaphoreErrorImageWithIdentifierNotFound:imageIdentifier];
    }
    return nil;
  }

  // Scale the image, if desired by a non-nil scalingFactorNumber.
  if (scalingFactorNumber != nil) {
    const CGFloat scalingFactor = scalingFactorNumber.floatValue;
    // Create an identifier combining the resource identifier and a rounded version of the scale.
    NSString *const scaledIdentifier = [NSString stringWithFormat:@"%@@%1.5f", imageIdentifier, scalingFactor];
    // See if we have already made a scaled copy.
    DEProspectiveResource *scaledResult = _prospectiveImageResources[scaledIdentifier];
    if (!scaledResult) {
      // Make a scaled copy of the source image. We
      NSImage *image = [NSImage de_imageWithData:result.data type:UTTypePNG.identifier];
      image = [image imageScaled:scalingFactor];
      if (NSData *const data = _dataFromImage(image)) {
        // Create a new result with the scaled image.
        scaledResult = [DEProspectiveResource imageResourceWithData:data
                                                           fileName:@"ImageScaled.png"
                                                        originScale:result.originScale];
        // Store the scaled image in the prospective image resources.
        NSMutableDictionary<NSString *, DEProspectiveResource *> *const mutableProspectiveImageResources =
          [_prospectiveImageResources mutableCopy];
        mutableProspectiveImageResources[scaledIdentifier] = scaledResult;
        _prospectiveImageResources = [mutableProspectiveImageResources copy];
      }
    }
    // If we got a scaled result, then use it. If we failed, we will just use the original,
    // which is better than nothing.
    if (scaledResult) {
      result = scaledResult;
    }
  }

  return result;
}

- (DELayer *)addRectangleLayer:(DESemaphoreRectangleLayer *)layer
                         state:(DESemaphoreReaderState *)state
                         error:(NSError *_Nullable *_Nonnull)outError
{
  // Setup patch
  DEPatchInstance *patch = [self patchWithPrototype:DEPatchPrototypeRectangleLayer state:state error:outError].instance;
  if (!patch) {
    return nil;
  }
  patch = [patch modelByChangingName:layer.name];
  [state.patches addObject:patch];

  // Set Port Values
  std::vector<DESemaphoreSetPortConfig> setPortConfigs {
    {DESemaphoreSetPortPosition, DESemaphoreSetRequired},
    {DESemaphoreSetPortSize, DESemaphoreSetRequired},
    {DESemaphoreSetPortBackgroundColor},
    {DESemaphoreSetPortEnable},
    {DESemaphoreSetPortAnchor},
    {DESemaphoreSetPortRotation},
    {DESemaphoreSetPortOpacity},
    {DESemaphoreSetPortBlendMode},
    {DESemaphoreSetPortMacroBorder},
    {DESemaphoreSetPortMacroShadow},
    {DESemaphoreSetPortCornerRadius},
    {DESemaphoreSetPortCornerSmoothing},
    {DESemaphoreSetPortMacroLayoutChild},
  };

  if (!deSemaphoreSetLayerPortValues(layer, patch, state, _source, outError, setPortConfigs)) {
    return nil;
  }

  // Return
  return deSemaphoreLayerHierarchy(patch);
}

- (DELayer *)addShapeLayer:(DESemaphoreShapeLayer *)layer
                     state:(DESemaphoreReaderState *)state
                     error:(NSError *_Nullable *_Nonnull)outError
{
  if (layer.path == nil) {
    DESemaphoreAddWarning([NSError semaphoreWarningForShapeHasNoPath]);
    return nil;
  }

  // Setup Shape Patch
  DEPatchInstance *shape = [self patchWithPrototype:DEPatchPrototypeShapeLayer state:state error:outError].instance;
  if (!shape) {
    return nil;
  }
  shape = [shape modelByChangingName:[layer.name stringByAppendingString:@" Shape"]];
  [state.patches addObject:shape];

  // Set Shape Port Values
  if (!deSemaphoreSetLayerPortValues(
        layer,
        shape,
        state,
        _source,
        outError,
        {
          {DESemaphoreSetPortShape, DESemaphoreSetRequired},
          {DESemaphoreSetPortPosition, DESemaphoreSetRequired},
          {DESemaphoreSetPortSize, DESemaphoreSetRequired},
          {DESemaphoreSetPortForegroundColor}, // NOTE: Shape uses ForegroundColor instead of StrokeColor (#12386236)
          {DESemaphoreSetPortEnable},
          {DESemaphoreSetPortAnchor},
          {DESemaphoreSetPortRotation},
          {DESemaphoreSetPortOpacity},
          {DESemaphoreSetPortBlendMode},
          {DESemaphoreSetPortMacroBorder},
          {DESemaphoreSetPortMacroShadow},
          {DESemaphoreSetPortMacroLayoutChild},
        })) {
    return nil;
  }

  // Return
  return deSemaphoreLayerHierarchy(shape);
}

- (DELayer *)addTextLayer:(DESemaphoreTextLayer *)layer
                    state:(DESemaphoreReaderState *)state
                    error:(NSError *_Nullable *_Nonnull)outError
{
  // Setup Patch
  DEPatchInstance *patch = [self patchWithPrototype:DEPatchPrototypeTextLayer state:state error:outError].instance;
  if (!patch) {
    return nil;
  }
  patch = [patch modelByChangingName:layer.name];
  [state.patches addObject:patch];

  // Set Port Values
  if (!deSemaphoreSetLayerPortValues(
        layer,
        patch,
        state,
        _source,
        outError,
        {
          {DESemaphoreSetPortPosition, DESemaphoreSetRequired, DESemaphoreSetPortContextText},
          {DESemaphoreSetPortSize, DESemaphoreSetRequired, DESemaphoreSetPortContextText},
          {DESemaphoreSetPortText, DESemaphoreSetRequired},
          {DESemaphoreSetPortForegroundColor, DESemaphoreSetOptional, DESemaphoreSetPortContextText},
          {DESemaphoreSetPortEnable},
          {DESemaphoreSetPortAnchor, DESemaphoreSetOptional, DESemaphoreSetPortContextText},
          {DESemaphoreSetPortFontName},
          {DESemaphoreSetPortFontSize},
          {DESemaphoreSetPortFontCharacterSpacing},
          {DESemaphoreSetPortFontLineHeight},
          {DESemaphoreSetPortFontParagraphSpacing},
          {DESemaphoreSetPortTextHorizontalAlignment},
          {DESemaphoreSetPortTextVerticalAlignment},
          {DESemaphoreSetPortTextAttributes},
          {DESemaphoreSetPortRotation},
          {DESemaphoreSetPortOpacity},
          {DESemaphoreSetPortBlendMode},
          {DESemaphoreSetPortMacroShadow},
          {DESemaphoreSetPortMacroLayoutChild},
        })) {
    return nil;
  }

  // Return
  return deSemaphoreLayerHierarchy(patch);
}

- (DELayer *)addOvalLayer:(DESemaphoreEllipseLayer *)layer
                    state:(DESemaphoreReaderState *)state
                    error:(NSError *_Nullable *_Nonnull)outError
{
  // Setup Patch
  DEPatchInstance *patch = [self patchWithPrototype:DEPatchPrototypeEllipse state:state error:outError].instance;
  if (!patch) {
    return nil;
  }
  patch = [patch modelByChangingName:layer.name];
  [state.patches addObject:patch];

  // Set Port Values
  if (!deSemaphoreSetLayerPortValues(layer,
                                     patch,
                                     state,
                                     _source,
                                     outError,
                                     {
                                       {DESemaphoreSetPortPosition, DESemaphoreSetRequired},
                                       {DESemaphoreSetPortSize, DESemaphoreSetRequired},
                                       {DESemaphoreSetPortBackgroundColor},
                                       {DESemaphoreSetPortEnable},
                                       {DESemaphoreSetPortAnchor},
                                       {DESemaphoreSetPortRotation},
                                       {DESemaphoreSetPortOpacity},
                                       {DESemaphoreSetPortBlendMode},
                                       {DESemaphoreSetPortMacroBorder},
                                       {DESemaphoreSetPortMacroShadow},
                                       {DESemaphoreSetPortMacroLayoutChild},
                                     })) {
    return nil;
  }

  // Return
  return deSemaphoreLayerHierarchy(patch);
}

#pragma mark - operation addImage

- (NSDictionary<NSString *, DEProspectiveResource *> *)addImages:(NSArray<DESemaphoreImage *> *)images
                                                           state:(DESemaphoreReaderState *)state
                                                           error:(NSError *_Nullable *_Nonnull)outError
{
  using diamond::math::FloatsEqual;

  NSMutableDictionary<NSString *, DEProspectiveResource *> *result = [NSMutableDictionary new];

  NSMutableSet<NSString *> *emptyImageResources = [NSMutableSet new];

  __block NSError *resourceError = nil;
  [images enumerateObjectsUsingBlock:^(DESemaphoreImage *image, NSUInteger idx, BOOL *stop) {
    NSString *imageIdentifier = [NSString stringWithFormat:@"%@", @(idx)];

    DEProspectiveResource *resource = [self _addImage:image state:state error:&resourceError];
    if (resourceError) {
      *stop = YES;
    } else if (resource) {
      result[imageIdentifier] = resource;
    }
  }];

  if (resourceError) {
    if (outError) {
      *outError = resourceError;
    }
    result = nil;
  }

  _emptyImageResources = [emptyImageResources copy];

  return result;
}

static NSData *_Nullable _dataFromImage(NSImage *_Nullable const image)
{
  if (NSData *const tiffData = image.TIFFRepresentation) {
    NSBitmapImageRep *const imageRep = [[NSBitmapImageRep alloc] initWithData:tiffData];
    return [imageRep representationUsingType:NSBitmapImageFileTypePNG properties:@ {}];
  }
  return nil;
}

- (nullable DEProspectiveResource *)_addImage:(DESemaphoreImage *)image
                                        state:(DESemaphoreReaderState *)state
                                        error:(NSError *_Nullable *_Nonnull)outError
{
  NSData *imageData;

  if (NSString *const imageURLString = image.url) {
    // This version uses URLs for images instead of base64
    NSURL *const imageURL = [NSURL URLWithString:imageURLString];
    if (imageURL) {
      NSImage *const semaphoreImage = [[NSImage alloc] initWithContentsOfURL:imageURL];
      imageData = _dataFromImage(semaphoreImage);
      if (!semaphoreImage || !imageData) {
        DESemaphoreAddWarning([NSError semaphoreErrorImageDownloadFailed]);
      }
    }
  } else if (NSString *base64EncodedImage = image.data) {
    // initWithbase64EncodedString doesn't want the encoding prefix and we don't currently receive it, but just
    // make sure it is not there so we don't fail if a plugin decides to send it.
    NSString *base64EncodingPrefix = @"data:image/png;base64,";
    if ([base64EncodedImage hasPrefix:base64EncodingPrefix]) {
      base64EncodedImage = [base64EncodedImage substringFromIndex:base64EncodingPrefix.length];
    }

    imageData = [[NSData alloc] initWithBase64EncodedString:base64EncodedImage options:0];
    if (!imageData) {
      DESemaphoreAddWarning([NSError semaphoreErrorImageDecodingFailed]);
    }
  } else {
    DESemaphoreAddWarning([NSError semaphoreErrorImageNotProvided]);
  }

  // Override density if specified by image.
  CGFloat density = 1;
  if (image.density) {
    density = [image.density.val floatValue];
  }

  // Make sure we got something from url or data properties.
  if (!imageData) {
    const CGSize placeholderSize = CGSizeMake(MAX(image.width, 1), MAX(image.height, 1));
    NSImage *const placeholderImage = [NSImage de_placeholderImageWithSize:placeholderSize scale:density];
    imageData = _dataFromImage(placeholderImage);
  }

  return [DEProspectiveResource imageResourceWithData:imageData fileName:@"Image.png" originScale:density];
}

#pragma mark - Helpers

- (DELibraryInstance)patchWithPrototype:(NSString *)prototype
                                  state:(DESemaphoreReaderState *)state
                                  error:(NSError **)outError
{
  DELibraryInstance model = [_patchLibrary defaultNewInstanceForPrototype:prototype];
  if (!model.instance) {
    if (outError) {
      *outError = [NSError semaphoreErrorPatchUnavailable:prototype];
    }
    return {};
  }
  [state.values addEntriesFromDictionary:model.values];
  return model;
}

// Semaphore expects layers to be anchored in the top-left corner by default, but we usually insert
// layers in studio anchored in the middle-middle. Changing all the internal layers is not worth the
// hassle, but we can easily just change the top level to be anchored middle-middle and everything
// underneath will just be relative to that.
- (void)_anchorCenterRootLayersInLayerHierachy:(DELayer *)layerHierarchy state:(DESemaphoreReaderState *)state
{
  [layerHierarchy.sublayers enumerateObjectsUsingBlock:^(DELayer *sublayerHierarchyModel, NSUInteger idx, BOOL *stop) {
    // Find the corresponding patch.
    DEPatchInstance *patch = [state.patches
      de_firstObjectPassingTest:^BOOL(DEPatchInstance *candidatePatch, NSUInteger innerIdx, BOOL *innerStop) {
        return candidatePatch.identifier == sublayerHierarchyModel.identifier;
      }];
    if (!patch) {
      return;
    }

    // Find the anchor port.
    DEPortModel *anchorPort = [patch findInputPortWithTag:DELayerPortTag::Anchor];
    if (!anchorPort) {
      return;
    }

    // Set/overwrite the anchor value.
    state.values[@(anchorPort.identifier)] = [DEValue valueWithFloatVec2: {0.5, 0.5}];
  }];
}

@end

NS_ASSUME_NONNULL_END
