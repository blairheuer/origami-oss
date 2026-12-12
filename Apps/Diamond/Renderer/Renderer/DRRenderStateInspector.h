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

#import <memory>

#import <Foundation/Foundation.h>

#import <RendererBase/DRIdentifier.h>
#import <Utils/DDefines.h>
#import <diamond/foundation/PatchIndexPath.h>
#import <diamond/foundation/RenderStateInspector.h>
#import <diamond/foundation/render_layer.h>
#import <diamond/foundation/types.h>

NS_ASSUME_NONNULL_BEGIN

@class DEPatchIndexPathModel;
@class DREditingLayerInfo;

static const diamond::engine::Point kCenterAnchorPoint = {0.5, 0.5};
static const diamond::engine::Point kTopLeftAnchorPoint = {0.0, 0.0};

D_FINAL_CLASS
@interface DRRenderStateInspector : NSObject
D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithRenderStateInspector:
  (std::shared_ptr<diamond::engine::RenderStateInspector>)renderStateInspector NS_DESIGNATED_INITIALIZER;

- (void)updateRenderStateInspector:(std::shared_ptr<diamond::engine::RenderStateInspector>)renderStateInspector;

#pragma mark - Search

/// Returns the identifier of the immediate parent of the passed in layer or DRIdentifierInvalid if there's no parent found
- (DRIdentifier)findParentOfLayerWithIdentifier:(DRIdentifier)identifier;

// TODO: Deprecate this in favor of a method that takes in a PatchIndexPath.
/// Find the layer with the given patch identifier and the corresponding loop index.
- (const diamond::engine::RenderLayer &)findRenderLayerMustCheckIfValid:(DRIdentifier)patch
                                                              loopIndex:(NSUInteger)loopIndex;

// TODO: Deprecate this in favor of a method that takes in a PatchIndexPath.
/// Find the layer with the given patch identifier and the corresponding loop index, setting the boolean flag enabled to true
/// if the layer is enabled.
- (const diamond::engine::RenderLayer &)findRenderLayerMustCheckIfValid:(DRIdentifier)patch
                                                              loopIndex:(NSUInteger)loopIndex
                                                                enabled:(nullable BOOL *)enabled;

- (const diamond::engine::RenderLayer &)findRenderLayerMustCheckIfValid:
  (const diamond::engine::PatchIndexPath &)layerPath;

#pragma mark - Hit Testing

/// Returns the farthest descendant of the root layer in the view hierarchy with an associated enabled interaction patch
/// that contains a specified point and its ancestors which also have an associated enabled interaction patch.
///
/// The first object will be the layer and the rest of the array will be the ancestors, if any, ordered from the layer
/// down to the root.
///
/// Input point is defined from top left of outputView.
- (nullable NSArray<DEPatchIndexPathModel *> *)hitLayerAndInteractiveAncestorsForPoint:(CGPoint)point;

/// Returns the farthest descendant of the root layer in the view hierarchy with an associated enabled hover patch
/// that contains a specified point and its ancestors which also have an associated enabled hover patch.
///
/// The first object will be the layer and the rest of the array will be the ancestors, if any, ordered from the layer
/// down to the root.
///
/// Input point is defined from top left of outputView.
- (nullable NSArray<DEPatchIndexPathModel *> *)hoveredLayerAndAncestorsForPoint:(CGPoint)point;

// TODO: Deprecate this in favor of a method that takes in a PatchIndexPath.
/// Return the layer identifiers of the hit layer for a given point and ancestors,
/// or an empty array if no layer is hit. Hits everything.
/// Input point is defined from top left of outputView
/// If parent == DRIdentifierInvalid the hit test will occur from the root layer of the renderer
/// rootIdentifier can be DRIdentifierInvalid.
/// rootSize is an override of the default size of the root can be CGSizeZero.
/// filter is an optional block which can be used to decide which layers are included/excluded from the hit test results.
/// If you return NO from the filter block for a specified layer identifier then this layer (and any children) will not be included in the hit test results
- (NSArray<DEPatchIndexPathModel *> *)
  hitTestLayerPatchAndAncestorsForEditing:(CGPoint)point
                              parentLayer:(DRIdentifier)parent
                                loopIndex:(NSUInteger)loopIndex
                           rootIdentifier:(DRIdentifier)rootIdentifier
                                 rootSize:(CGSize)size
                              passingTest:(BOOL (^)(const diamond::engine::PatchIndexPath &path))filter;

// TODO: Deprecate this in favor of a method that takes in a PatchIndexPath.
/// Return the layer identifiers of the hit layer for a given rect and ancestors,
/// or an empty array if no layer is hit. Hits everything.
/// Input rect is defined from top left of outputView
/// If parent == DRIdentifierInvalid the hit test will occur from the root layer of the renderer
/// rootIdentifier can be DRIdentifierInvalid.
/// rootSize is an override of the default size of the root can be CGSizeZero.
/// filter is an optional block which can be used to decide which layers are included/excluded from the hit test results.
/// If you return NO from the filter block for a specified layer identifier then this layer (and any children) will not be included in the hit test results
- (NSArray<NSArray<DEPatchIndexPathModel *> *> *)
  hitTestLayerPatchAndAncestorsForEditingInRect:(CGRect)rect
                                    parentLayer:(DRIdentifier)parent
                                      loopIndex:(NSUInteger)loopIndex
                                 rootIdentifier:(DRIdentifier)rootIdentifier
                                       rootSize:(CGSize)size
                                    passingTest:(BOOL (^)(const diamond::engine::PatchIndexPath &path))filter;

#pragma mark - Geometry

/// Converts a point in the output layer to a diamond coordinate.
/// Input point is defined from top left of outputView
/// If the patch is 0, then point will be converted to the root layer's coordinate system (center origin).
/// rootIdentifier can be DRIdentifierInvalid.
/// rootSize is an override of the default size of the root can be CGSizeZero
/// Output point will be in the diamond coordinate system, that is to say with layer center as the origin.
- (CGPoint)convertPointToRoot:(CGPoint)point rootIdentifier:(DRIdentifier)rootIdentifier rootSize:(CGSize)size;
- (CGPoint)convertPoint:(CGPoint)point
            toLayerPath:(const diamond::engine::PatchIndexPath &)layerPath
         rootIdentifier:(DRIdentifier)rootIdentifier
               rootSize:(CGSize)size;
- (CGPoint)convertPoint:(CGPoint)point
            toLayerPath:(const diamond::engine::PatchIndexPath &)layerPath
             relativeTo:(const diamond::engine::Point &)relativeTo
         rootIdentifier:(DRIdentifier)rootIdentifier
               rootSize:(CGSize)size;

// TODO: Deprecate this in favor of a method that takes in a PatchIndexPath.
/// Converts a rect in the output layer to diamond coordinates.
/// Input rect is defined from top left of outputView
/// If the patch is 0, then rect will be converted to the root layer's coordinate system (center origin).
/// rootIdentifier can be DRIdentifierInvalid.
/// rootSize is an override of the default size of the root can be CGSizeZero
/// Output rect will be in the diamond coordinate system, that is to say with layer center as the origin.
- (CGRect)convertRect:(CGRect)rect
         toLayerPatch:(DRIdentifier)patch
            loopIndex:(NSUInteger)loopIndex
       rootIdentifier:(DRIdentifier)rootIdentifier
             rootSize:(CGSize)size;

// TODO: Deprecate this in favor of a method that takes in a PatchIndexPath.
/// Gets the screen-space rect for a patch
/// rootIdentifier can be DRIdentifierInvalid.
/// rootSize is an override of the default size of the root can be CGSizeZero
/// Output rect is defined with origin as the top left of outputView, with size extending down and right
- (CGRect)boundingRectForLayerPatch:(DRIdentifier)patch
                          loopIndex:(NSUInteger)loopIndex
                     rootIdentifier:(DRIdentifier)rootIdentifier
                           rootSize:(CGSize)size;

/// Gets the screen-space rect for a patch
/// rootIdentifier can be DRIdentifierInvalid.
/// rootSize is an override of the default size of the root can be CGSizeZero
/// Output rect is defined with origin as the top left of outputView, with size extending down and right
- (CGRect)boundingRectForLayerPath:(const diamond::engine::PatchIndexPath &)layerPath
                    rootIdentifier:(DRIdentifier)rootIdentifier
                          rootSize:(CGSize)size;

// TODO: Deprecate this in favor of a method that takes in a PatchIndexPath.
/// Gets the screen-space rect for the parent of patch
/// rootIdentifier can be DRIdentifierInvalid.
/// rootSize is an override of the default size of the root can be CGSizeZero
/// Output rect is defined with origin as the top left of outputView, with size extending down and right
- (CGRect)boundingRectOfLayerParent:(DRIdentifier)patch
                          loopIndex:(NSUInteger)loopIndex
                     rootIdentifier:(DRIdentifier)rootIdentifier
                           rootSize:(CGSize)size;

// TODO: Deprecate this in favor of a method that takes in PatchIndexPaths.
/// Gets the screen-space rect union for all patch IDs specified
/// rootIdentifier can be DRIdentifierInvalid.
/// rootSize is an override of the default size of the root can be CGSizeZero
/// Output rect is defined with origin as the top left of outputView, with size extending down and right
- (CGRect)boundingRectForLayerPatches:(NSArray<NSNumber *> *)patches
                       rootIdentifier:(DRIdentifier)rootIdentifier
                             rootSize:(CGSize)size;

/// Converts the position of the current layer to match the parent rectangle.
/// rootIdentifier can be DRIdentifierInvalid.
/// rootSize is an override of the default size of the root can be CGSizeZero
- (diamond::engine::FloatVec3)convertLayerPathPosition:(const diamond::engine::PatchIndexPath &)layerPath
                                        fromParentRect:(CGRect)parentRect
                                        rootIdentifier:(DRIdentifier)rootIdentifier
                                              rootSize:(CGSize)size;

- (diamond::engine::FloatVec3)convertLayerIDPosition:(DRIdentifier)layer
                                      fromParentRect:(CGRect)parentRect
                                           loopIndex:(NSUInteger)loopIndex
                                      rootIdentifier:(DRIdentifier)rootIdentifier
                                            rootSize:(CGSize)size;

// TODO: Deprecate this in favor of a method that takes in a PatchIndexPath.
/// These functions can be used for an editor attached to this renderer to get info about the layers positioning and transforms
/// rootIdentifier can be DRIdentifierInvalid.
/// rootSize is an override of the default size of the root can be CGSizeZero
/// One accepts a patch identifier, to search for the layer, the other one accepts directly the layer.
- (nullable DREditingLayerInfo *)layerInfoForEditingForLayerPatch:(DRIdentifier)patch
                                                        loopIndex:(NSUInteger)loopIndex
                                                   rootIdentifier:(DRIdentifier)rootIdentifier
                                                         rootSize:(CGSize)size;

- (nullable DREditingLayerInfo *)layerInfoForEditingForLayerPath:(const diamond::engine::PatchIndexPath &)layerPath
                                                  rootIdentifier:(DRIdentifier)rootIdentifier
                                                        rootSize:(CGSize)size;

@end

NS_ASSUME_NONNULL_END
