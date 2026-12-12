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

#import "DESemaphoreWriter.h"

#import <vector>

#import <DEDevice/DEDeviceInfo.h>
#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DECanvasController.h>
#import <EditorLib/DEResourceManager.h>
#import <EditorLib/DESemaphoreConstants.h>
#import <EditorLib/DESemaphoreLayerWriters.h>
#import <EditorLib/DESemaphoreWriterState.h>
#import <EditorRemodel/DEEditorFocus.h>
#import <EngineBridge/DEEngineBridge.h>
#import <Model/DECanvasStateModel.h>
#import <Model/DEComposition.h>
#import <Model/DEIdentifier.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchModel.h>
#import <Model/DEResourceInfo.h>
#import <Model/DEResourceInfo+Utils.h>
#import <Model/DEValue.h>
#import <Model/NSNumber+DEIdentifier.h>
#import <Utils/NSArray+DAdditions.h>
#import <Utils/NSDictionary+DAdditions.h>

using diamond::engine::RenderLayerHierarchy;
using diamond::engine::RenderState;

typedef folly::F14FastMap<DEIdentifier, RenderState> EvaluatorIDRenderStateMap;

#pragma mark - Find Hierarchy

/// Recursively finds the hierarchy for the given layer or its parent.
static std::optional<RenderLayerHierarchy> findHierarchyHelper(const diamond::engine::PatchID layerID,
                                                               const RenderLayerHierarchy &currentHierarchy,
                                                               const RenderLayerHierarchy &parentHierarchy,
                                                               const bool findParent)
{
  if (currentHierarchy.layerPath.legacyPatchID() == layerID) {
    return findParent ? parentHierarchy : currentHierarchy;
  }

  for (const auto &sublayerHierarchy : currentHierarchy.sublayers) {
    const auto result = findHierarchyHelper(layerID, sublayerHierarchy, currentHierarchy, findParent);
    if (result.has_value()) {
      return result;
    }
  }

  for (const auto &maskedLayerHierarchy : currentHierarchy.maskedLayers) {
    const auto result = findHierarchyHelper(layerID, maskedLayerHierarchy, currentHierarchy, findParent);
    if (result.has_value()) {
      return result;
    }
  }

  return std::nullopt;
}

/// Finds the hierarchy for the given layer.
static std::optional<diamond::engine::RenderLayerHierarchy> findHierarchy(const RenderState &renderState,
                                                                          const diamond::engine::PatchID layerID)
{
  return findHierarchyHelper(layerID, renderState.rootHierarchy(), renderState.rootHierarchy(), false);
}

/// Finds the hierarchy for the parent of the given layer.
static std::optional<diamond::engine::RenderLayerHierarchy> findParentHierarchy(const RenderState &renderState,
                                                                                const diamond::engine::PatchID layerID)
{
  return findHierarchyHelper(layerID, renderState.rootHierarchy(), renderState.rootHierarchy(), true);
}

#pragma mark - DESemaphoreWriter

NS_ASSUME_NONNULL_BEGIN

@implementation DESemaphoreWriter {
  DEComposition *_composition;
  NSDictionary<NSNumber *, DEValue *> *_portValues;
  DEEngineBridge *_engineBridge;
  DECanvasController *_canvasController;
  DEResourceManager *_resourceManager;
  DEDeviceInfo *_device;
  dispatch_queue_t _workQueue;
}

- (instancetype)initWithComposition:(DEComposition *)composition
                         portValues:(NSDictionary<NSNumber *, DEValue *> *)portValues
                       engineBridge:(DEEngineBridge *)engineBridge
                   canvasController:(DECanvasController *)canvasController
                    resourceManager:(DEResourceManager *)resourceManager
                             device:(DEDeviceInfo *)device
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _composition = composition;
  _portValues = [portValues copy];
  _engineBridge = engineBridge;
  _canvasController = canvasController;
  _resourceManager = resourceManager;
  _device = device;

  _workQueue = dispatch_queue_create("com.facebook.Diamond.SemaphoreWriter", DISPATCH_QUEUE_SERIAL);
  DEMarkQueue(_workQueue);

  return self;
}

// Finds the layers in the specified desiredLayers that are contained in the layer hierarchy.
// Will not return desiredLayers that are contained within other desiredLayers.
static NSArray<NSNumber *> *filterDesiredLayers(const RenderLayerHierarchy &hierarchy, NSSet<NSNumber *> *desiredLayers)
{
  NSNumber *layerID = @(hierarchy.layerPath.legacyPatchID());

  // If this layer is in the desired set, then we should return it. All desired sublayers will be
  // implicitly ignored, since we won't recurse to find them.
  if ([desiredLayers containsObject:layerID]) {
    return @[ layerID ];
  }

  NSArray<NSNumber *> * (^recurseOnSublayers)(const std::vector<RenderLayerHierarchy> &) =
    ^NSArray<NSNumber *> *(const std::vector<RenderLayerHierarchy> &sublayers)
  {
    NSMutableArray<NSNumber *> *result = nil;
    for (const auto &sublayer : sublayers) {
      NSArray<NSNumber *> *sublayerResult = filterDesiredLayers(sublayer, desiredLayers);
      if (sublayerResult) {
        if (result) {
          [result addObjectsFromArray:sublayerResult];
        } else {
          result = [sublayerResult mutableCopy];
        }
      }
    }
    return result;
  };

  NSArray<NSNumber *> *sublayersResult = recurseOnSublayers(hierarchy.sublayers);
  NSArray<NSNumber *> *maskedLayersResult = recurseOnSublayers(hierarchy.maskedLayers);

  if (sublayersResult != nil && maskedLayersResult != nil) {
    return [sublayersResult arrayByAddingObjectsFromArray:maskedLayersResult];
  } else if (sublayersResult != nil) {
    return sublayersResult;
  } else if (maskedLayersResult != nil) {
    return maskedLayersResult;
  } else {
    return nil;
  }
}

- (void)semaphoreDictionaryForFocus:(DEEditorFocus *)focus
                  canvasStateFilter:(nullable DESemaphoreWriterCanvasStateFilterBlock)stateFilter
                         completion:(void (^)(NSDictionary *semaphore, NSError *error))completion
{
  NSParameterAssert(completion);

  // Strong-reference to self to keep this alive.
  dispatch_async(_workQueue, ^{
    [self _semaphoreDictionaryForFocus:focus canvasStateFilter:stateFilter completion:completion];
  });
}

- (void)_semaphoreDictionaryForFocus:(nullable DEEditorFocus *)focus
                   canvasStateFilter:(nullable DESemaphoreWriterCanvasStateFilterBlock)stateFilter
                          completion:(void (^)(NSDictionary *_Nullable semaphore, NSError *_Nullable error))completion
{
  NSParameterAssert(completion);
  DEReportMustFixIfNotOnMarkedQueue(_workQueue);

  if (focus.target == DEEditorFocusTargetNone || focus.target == DEEditorFocusTargetCanvasState) {
    // Focus is nothing or a canvas state, so we'll export some canvas states.

    NSArray<DECanvasStateModel *> *canvasStates = nil;
    if (focus.target == DEEditorFocusTargetCanvasState) {
      // If a specific canvas state is selected, then filter down to just that one.
      auto canvasState = [_composition findCanvasState:focus.selectedCanvasState];
      if (canvasState) {
        canvasStates = @[ canvasState ];
      }
    } else {
      // No specific state selected, so include all of them.
      canvasStates = _composition.canvasStates;
    }

    if (canvasStates.count) {
      [self _semaphoreDictionaryForCanvasStates:canvasStates canvasStateFilter:stateFilter completion:completion];
    } else {
      completion(nil, nil); // Nothing to return
    }
  } else if (focus.selectedPatches.count) {
    // Patches selected, so just export the selected patches.

    // TODO(blair): Need to figure out if we need to get a different Evaluator
    // than the default one, in case the layer is selected in a given canvas state.

    // Strong-references to self to keep this alive.
    [_engineBridge
      renderStateForEvaluatorID:DEIdentifierInvalid
                     completion:^(RenderState renderState) {
                       dispatch_async(self->_workQueue, ^{
                         // If specific patches are focused, then we want to try to filter them down just to the ancestors,
                         // so we do not include children multiple times.
                         NSArray<NSNumber *> *layers =
                           filterDesiredLayers(renderState.rootHierarchy(), [NSSet setWithArray:focus.selectedPatches]);
                         if (layers.count) {
                           [self _semaphoreDictionaryForLayers:layers renderState:renderState completion:completion];
                         } else {
                           completion(nil, nil); // Nothing to return
                         }
                       });
                     }];
  } else {
    completion(nil, nil); // Nothing to return
  }
}

- (void)_semaphoreDictionaryForLayers:(NSArray<NSNumber *> *)layers
                          renderState:(RenderState)renderState
                           completion:(void (^)(NSDictionary *semaphore, NSError *error))completion
{
  DEReportMustFixIfNotOnMarkedQueue(_workQueue);

  // Then get layer hierarchies for the base set of layers so that we can use the
  // same logic we do when reading sublayers within layers.
  __block std::vector<diamond::engine::RenderLayerHierarchy> sublayers;
  sublayers.reserve(layers.count);
  [layers enumerateObjectsUsingBlock:^(NSNumber *layerID, NSUInteger idx, BOOL *stop) {
    const auto foundHierarchy = findHierarchy(renderState, [layerID deIdentifierValue]);
    if (foundHierarchy.has_value()) {
      sublayers.push_back(*foundHierarchy);
    }
  }];

  DECanvasStateModel *firstState = _composition.canvasStates.firstObject;

  // Initial state that will be passed down to everything.
  DESemaphoreWriterState *state = [[DESemaphoreWriterState
    initialStateWithComposition:_composition
                   canvasStates:@[ firstState ]
           canvasStatePositions:@{} // Will default to 0,0 for us
                     portValues:_portValues
               canvasController:_canvasController
                         device:_device] rootStateWithRenderState:renderState canvasState:firstState];

  // This will recursively do all the work.
  auto semaphoreLayers = [self _semaphoreForSublayers:sublayers state:state];

  [self _semaphoreDictionaryCompleteWithLayers:semaphoreLayers state:state completion:completion];
}

- (void)_renderStatesForCanvasStates:(NSArray<DECanvasStateModel *> *)canvasStates
                          completion:(void (^)(EvaluatorIDRenderStateMap renderStateMap))completion
{
  DEReportMustFixIfNotOnMarkedQueue(_workQueue);

  __block EvaluatorIDRenderStateMap result;
  __block NSInteger resultsToWaitFor = canvasStates.count;

  // Call this block after we have the Evalautor for each state, so we can know
  // when we have all the results and are ready to return them.
  dispatch_queue_t workQueue = _workQueue;
  void (^completedFetchingState)() = ^{
    DECReportMustFixIfNotOnMarkedQueue(workQueue);

    // Reduce count of results we are waiting for because we got one more.
    resultsToWaitFor--;

    // If still waiting for any other results, then stop here.
    if (resultsToWaitFor > 0) {
      return;
    }

    // We have all the results, so call the completion handler.
    completion(result);
  };

  NSMutableSet<NSNumber *> *fetchingEvaluatorIDs = [NSMutableSet set];
  [canvasStates enumerateObjectsUsingBlock:^(DECanvasStateModel *state, NSUInteger idx, BOOL *stop) {
    const DEIdentifier evaluatorID = state.evaluatorID;

    NSNumber *evaluatorIDObject = @(evaluatorID);
    if ([fetchingEvaluatorIDs containsObject:evaluatorIDObject]) {
      // Already fetching this one, so we can just mark it as fetched.
      completedFetchingState();
    } else {
      // Add Evaluator identifiers to set so that we will only fetch it once.
      [fetchingEvaluatorIDs addObject:evaluatorIDObject];

      // Fetch the renderState for this Evaluator.
      [self->_engineBridge renderStateForEvaluatorID:evaluatorID
                                          completion:^(RenderState evaluatorRenderState) {
                                            dispatch_async(self->_workQueue, ^{
                                              // Add to results and call block to mark fetch completed.
                                              result[evaluatorID] = evaluatorRenderState;
                                              completedFetchingState();
                                            });
                                          }];
    }
  }];
}

- (void)_semaphoreDictionaryForCanvasStates:(NSArray<DECanvasStateModel *> *)canvasStates
                          canvasStateFilter:(DESemaphoreWriterCanvasStateFilterBlock)stateFilter
                                 completion:(void (^)(NSDictionary *semaphore, NSError *error))completion
{
  DEReportMustFixIfNotOnMarkedQueue(_workQueue);

  // Strong-references to self to keep this alive.
  dispatch_queue_t workQueue = _workQueue;
  [self _renderStatesForCanvasStates:canvasStates
                          completion:^(EvaluatorIDRenderStateMap renderStateMap) {
                            DECReportMustFixIfNotOnMarkedQueue(workQueue);

                            // Build canvas tree with canvas states and figure out positions of each state.
                            NSDictionary<NSNumber *, NSValue *> *positions =
                              [self _calculatePositionsForCanvasStates:canvasStates];

                            // Initial state that will be passed down to everything.
                            DESemaphoreWriterState *initialState =
                              [DESemaphoreWriterState initialStateWithComposition:self->_composition
                                                                     canvasStates:canvasStates
                                                             canvasStatePositions:positions
                                                                       portValues:self->_portValues
                                                                 canvasController:self->_canvasController
                                                                           device:self->_device];

                            NSArray<NSDictionary *> *semaphoreLayers =
                              [self _semaphoreLayersForCanvasStates:canvasStates
                                                  canvasStateFilter:stateFilter
                                                     renderStateMap:renderStateMap
                                                       initialState:initialState];

                            [self _semaphoreDictionaryCompleteWithLayers:semaphoreLayers
                                                                   state:initialState
                                                              completion:completion];
                          }];
}

- (NSDictionary<NSNumber *, NSValue *> *)_calculatePositionsForCanvasStates:
  (NSArray<DECanvasStateModel *> *)canvasStates
{
  NSMutableDictionary<NSNumber *, NSValue *> *positions = [NSMutableDictionary new];

  for (DECanvasStateModel *canvasState : canvasStates) {
    positions[@(canvasState.stateID)] = [NSValue valueWithPoint:canvasState.absolutePosition];
  }

  // Shift all the artboards so that the top-left is at 0,0
  __block CGPoint canvasOrigin = CGPointMake(CGFLOAT_MAX, CGFLOAT_MAX);
  [positions enumerateKeysAndObjectsUsingBlock:^(NSNumber *key, NSValue *positionValue, BOOL *stop) {
    const CGPoint position = positionValue.pointValue;
    if (canvasOrigin.x > position.x) {
      canvasOrigin.x = position.x;
    }
    if (canvasOrigin.y > position.y) {
      canvasOrigin.y = position.y;
    }
  }];

  // Shift all the positions based on the origin for canvas.
  return [positions mapObjects:^id(NSNumber *key, NSValue *positionValue, BOOL *stop) {
    const CGPoint originalPosition = positionValue.pointValue;
    const CGPoint adjustedPosition =
      CGPointMake(originalPosition.x - canvasOrigin.x, originalPosition.y - canvasOrigin.y);
    return [NSValue valueWithPoint:adjustedPosition];
  }];
}

- (NSArray<NSDictionary *> *)_semaphoreLayersForCanvasStates:(NSArray<DECanvasStateModel *> *)canvasStates
                                           canvasStateFilter:(DESemaphoreWriterCanvasStateFilterBlock)stateFilter
                                              renderStateMap:(const EvaluatorIDRenderStateMap &)renderStateMap
                                                initialState:(DESemaphoreWriterState *)initialState
{
  DEReportMustFixIfNotOnMarkedQueue(_workQueue);

  NSMutableArray *result = [NSMutableArray new];
  for (DECanvasStateModel *canvasState : canvasStates) {
    // If we don't have a filter OR we filter this state and it's valid then generate the semaphore for it
    if (!stateFilter || stateFilter(canvasState)) {
      // Get the RenderState for the corresponding Evaluator.
      const RenderState &currentRenderState = renderStateMap.at(canvasState.evaluatorID);

      // The root of the render state will be the sublayer container within the canvas state, but
      // to understand the export better, we want the actual container, so we have to find the parent
      // of the current hierarchy.
      std::optional<RenderLayerHierarchy> h = findParentHierarchy(currentRenderState, canvasState.renderRootIdentifier);

      if (!h.has_value()) {
        // If this is a disabled artboard then we may need to grab the hierarchy directly based
        // on the render root identifier.
        const auto &renderRootH = currentRenderState.getHierarchyForRenderRootID(canvasState.renderRootIdentifier);
        if (renderRootH) {
          h = *renderRootH;
        } else {
          DEReportMustFix(@"Unable to find hierarchy for render root %llu for semaphore writer.",
                          canvasState.renderRootIdentifier);
        }
      }

      if (h.has_value()) {
        // Handle the current state if container found.

        __block DESemaphoreWriterState *rootState;
        dispatch_sync(dispatch_get_main_queue(), ^() {
          // This will throw an DEReportMustFixIfNotMainThread()
          rootState = [initialState rootStateWithRenderState:currentRenderState canvasState:canvasState];
        });

        // This will recursively do all the work for this canvas state.
        auto currentSemaphoreLayers = [self _semaphoreForSublayers:{*h} state:rootState];
        if (currentSemaphoreLayers.count) {
          [result addObjectsFromArray:currentSemaphoreLayers];
        }
      }
    }
  }

  return result;
}

- (void)_semaphoreDictionaryCompleteWithLayers:(NSArray<NSDictionary *> *)semaphoreLayers
                                         state:(DESemaphoreWriterState *)state
                                    completion:(void (^)(NSDictionary *semaphore, NSError *_Nullable error))completion
{
  DEReportMustFixIfNotOnMarkedQueue(_workQueue);

  // Put it all together.
  NSDictionary *semaphore = @{
    kDESemaphoreKeyVersion : @11,
    kDESemaphoreKeyLayers : semaphoreLayers ?: @[],
    kDESemaphoreKeyImages : [self _semaphoreImageDataForState:state],
    kDESemaphoreKeyDensity : @(self->_device.screenScale),
    kDESemaphoreKeySource : kDESemaphoreSourceOrigami,
  };
  completion(semaphore, nil);
}

- (void)semaphoreFileForFocus:(nullable DEEditorFocus *)focus
            canvasStateFilter:(nullable DESemaphoreWriterCanvasStateFilterBlock)stateFilter
              desiredFileName:(NSString *)desiredFileName
                   completion:(void (^)(NSURL *_Nullable semaphoreFileURL, NSError *error))completion
{
  NSParameterAssert(completion);

  [self semaphoreDictionaryForFocus:focus
                  canvasStateFilter:stateFilter
                         completion:^(NSDictionary *semaphore, NSError *error) {
                           // If we don't get a semaphore dictionary back, we cannot write anything to disk.
                           if (semaphore == nil) {
                             completion(nil, error);
                             return;
                           }

                           // Convert dictionary to semaphore string.
                           NSError *serializationError = nil;
                           NSData *semaphoreData = [NSJSONSerialization dataWithJSONObject:semaphore
                                                                                   options:0
                                                                                     error:&serializationError];
                           if (semaphoreData == nil) {
                             completion(nil, serializationError);
                             return;
                           }
                           NSString *semaphoreString = [[NSString alloc] initWithData:semaphoreData
                                                                             encoding:NSUTF8StringEncoding];

                           // Create a file URL in the temporary directory.
                           NSString *fileName = desiredFileName.length ? desiredFileName : @"semaphore.json";
                           NSURL *temp = [NSURL fileURLWithPath:NSTemporaryDirectory()];
                           NSURL *fileURL = [temp URLByAppendingPathComponent:fileName];
                           if (![fileURL.pathExtension isEqualToString:@"json"]) {
                             fileURL = [[fileURL URLByDeletingPathExtension] URLByAppendingPathExtension:@"json"];
                           }

                           // Write string to file.
                           NSError *writeError = nil;
                           if (![semaphoreString writeToURL:fileURL
                                                 atomically:YES
                                                   encoding:NSUTF8StringEncoding
                                                      error:&writeError]) {
                             fileURL = nil;
                           }
                           completion(fileURL, writeError);
                         }];
}

- (NSDictionary *)_semaphoreForLayerHierarchy:(const RenderLayerHierarchy &)hierarchy
                                        state:(DESemaphoreWriterState *)state
                                 maskedLayers:(NSArray<NSDictionary *> **)outMaskedLayers
{
  NSParameterAssert(outMaskedLayers);
  DEReportMustFixIfNotOnMarkedQueue(_workQueue);

  DESemaphoreLayerWriter *layerWriter = [DESemaphoreLayerWriters layerWriterForLayerHierarchy:hierarchy state:state];

  if (![layerWriter shouldIncludeSemaphore]) {
    return nil;
  }

  NSDictionary *semaphore = [layerWriter semaphore];
  if (semaphore) {
    if (layerWriter.canContainSublayers) {
      // Semaphore expects the sublayer key to be set on layers that can contain sublayers,
      // so we will always set this key in the result.
      NSArray *semaphoreSublayers = @[];

      // Compute sublayers if any.
      const auto &sublayers = layerWriter.sublayers;
      if (!sublayers.empty()) {
        DESemaphoreWriterState *childState = [state childStateWithParentSize:layerWriter.layerComputedSize
                                                                 parentScale:layerWriter.layerSpecifiedScale
                                                             parentSemaphore:semaphore];
        semaphoreSublayers = [self _semaphoreForSublayers:sublayers state:childState];
      }

      // Add sublayers to semaphore.
      NSMutableDictionary *mutableSemaphore = [semaphore mutableCopy];
      mutableSemaphore[kDESemaphoreKeyLayers] = semaphoreSublayers;
      semaphore = [mutableSemaphore copy];
    }

    // Recurse on any maskedLayers if any.
    const auto &maskedLayers = layerWriter.maskedLayers;
    if (!maskedLayers.empty()) {
      // NOTE: Masks do not use the childState because they are also positioned
      // within the parent, not as a sublayer!
      *outMaskedLayers = [self _semaphoreForSublayers:maskedLayers state:state];
    }
  }

  return semaphore;
}

- (NSArray<NSDictionary<NSString *, id> *> *)_semaphoreForSublayers:(const std::vector<RenderLayerHierarchy> &)sublayers
                                                              state:(DESemaphoreWriterState *)state
{
  DEReportMustFixIfNotOnMarkedQueue(_workQueue);

  NSMutableArray<NSDictionary *> *result = nil;
  if (!sublayers.empty()) {
    result = [[NSMutableArray alloc] initWithCapacity:sublayers.size()];

    BOOL lastHadMaskedLayers = NO;
    for (const auto &sublayerHierarchy : sublayers) {
      NSArray<NSDictionary *> *maskedLayers = nil;
      NSDictionary *sublayerSemaphore = [self _semaphoreForLayerHierarchy:sublayerHierarchy
                                                                    state:state
                                                             maskedLayers:&maskedLayers];
      if (sublayerSemaphore) {
        // If the last layer had masked layers, then we need to update this layer to indicate
        // that it is not part of the masked children of the previous layer.
        if (lastHadMaskedLayers) {
          NSMutableDictionary *m = [sublayerSemaphore mutableCopy];
          m[kDESemaphoreKeyMaskEnd] = @YES;
          sublayerSemaphore = [m copy];
          lastHadMaskedLayers = NO;
        }

        // Add sublayer to the results.
        [result addObject:sublayerSemaphore];

        // Add masked layers to results after sublayer, if any.
        if (maskedLayers) {
          lastHadMaskedLayers = YES;
          [result addObjectsFromArray:maskedLayers];
        }
      }
    }
  }
  return result;
}

- (NSArray<NSDictionary *> *)_semaphoreImageDataForState:(DESemaphoreWriterState *)state
{
  DEReportMustFixIfNotOnMarkedQueue(_workQueue);

  if (state.imageIdentifiers.count == 0) {
    return @[];
  }

  NSMutableArray *semaphoreImages = [NSMutableArray new];
  [state.imageIdentifiers enumerateObjectsUsingBlock:^(NSNumber *obj, NSUInteger idx, BOOL *stop) {
    // TODO(blair): This may not have access to default resources on components. Need to investigate.

    DEResourceInfo *info = [self->_resourceManager resourceInfoForOpaque:[obj deIdentifierValue]];
    NSURL *imageURL;
    if (info.type == DEResourceTypeImage) {
      imageURL = [info URLForType:DEResourceInfoURLTypeFile];
    } else if (info.type == DEResourceTypeVideo) {
      // TODO(blair): Update to get the current frame from the video when possible.
      imageURL = [info URLForType:DEResourceInfoURLTypePreview];
    }

    // TODO(blair): Error if imageURL is nil...
    NSImage *image = [[NSImage alloc] initWithContentsOfURL:imageURL];
    NSData *data = image.TIFFRepresentation;
    NSBitmapImageRep *imageRep = [[NSBitmapImageRep alloc] initWithData:data];
    data = [imageRep representationUsingType:NSBitmapImageFileTypePNG properties:@ {}];

    [semaphoreImages addObject:@{
      // TODO(blair): Handle error better!
      kDESemaphoreKeyImageData : [data base64EncodedStringWithOptions:0] ?: @"",
      // TODO(blair): Should these include scale?
      kDESemaphoreKeySizeWidth : @(info.size.width * info.scale),
      kDESemaphoreKeySizeHeight : @(info.size.height * info.scale),
    }];
  }];

  return semaphoreImages;
}

+ (NSString *)identifierForCanvasState:(DECanvasStateModel *)canvasState
{
  return [NSString stringWithFormat:@"%llu", canvasState.stateID];
}

@end

NS_ASSUME_NONNULL_END
