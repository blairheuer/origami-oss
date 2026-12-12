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

#ifndef DE_DECanvasGuidesModel_h
#define DE_DECanvasGuidesModel_h

#import <CoreGraphics/CoreGraphics.h>
#import <Foundation/Foundation.h>

#import <EditorLib/DECanvasManipulationOperation.h>
#import <EditorLib/DELayerHandle.h>
#import <Model/DEIdentifier.h>
#import <Model/DEValueType.h>

NS_ASSUME_NONNULL_BEGIN

@class DECanvasSnapResult;
@class DEPatchContainer;
@class DESnappingGuide;
@class DERendererInspector;

typedef CGRect (^DEGuideRectTransform)(CGRect r);

// The guide definitions are used to determine what edges of a layer get guides.
// For resizing we only want to snap on the edges we are actually manipulating
@interface DECanvasGuidesModel : NSObject

#pragma mark - Guide Calculation
+ (NSArray<DESnappingGuide *> *)staticGuidesForCurrentContainer:(DEPatchContainer *)currentContainer
                                               selectedLayerIds:(NSSet<NSNumber *> *)selectedLayerIds
                                                      stateSize:(CGSize)stateSize
                                         focusedLayerIdentifier:(DEIdentifier)focusedLayerIdentifier
                                              rendererInspector:(DERendererInspector *)rendererInspector
                                                      loopIndex:(NSUInteger)loopIndex
                                              capHeightBaseline:(BOOL)capHeightBaseline;

+ (NSArray<DESnappingGuide *> *)parentStaticGuidesForCurrentContainer:(DEPatchContainer *)currentContainer
                                                            stateSize:(CGSize)stateSize
                                               focusedLayerIdentifier:(DEIdentifier)focusedLayerIdentifier
                                                    rendererInspector:(DERendererInspector *)rendererInspector
                                                            loopIndex:(NSUInteger)loopIndex
                                                    capHeightBaseline:(BOOL)capHeightBaseline;

+ (NSArray<DESnappingGuide *> *)siblingStaticGuidesForCurrentContainer:(DEPatchContainer *)currentContainer
                                                      selectedLayerIds:(NSSet<NSNumber *> *)selectedLayerIds
                                                focusedLayerIdentifier:(DEIdentifier)focusedLayerIdentifier
                                                     rendererInspector:(DERendererInspector *)rendererInspector
                                                             loopIndex:(NSUInteger)loopIndex
                                                     capHeightBaseline:(BOOL)capHeightBaseline;

#pragma mark - Snapping
// The rectTransform and rectNormalize methods are optional and provide hooks to either scale/rotate
// the rect before performing the snapping calculation
+ (DECanvasSnapResult *)alignRectWithGuides:(CGRect)rect
                                  zoomScale:(CGFloat)zoomScale
                              rectTransform:(nullable DEGuideRectTransform)rectTransform
                              rectNormalize:(nullable DEGuideRectTransform)rectNormalize
                               guidesToSnap:(NSArray<DESnappingGuide *> *)staticGuides
                    manipulationConstraints:(DEManipulationConstraints)manipulationConstraints;
;

@end

@interface DECanvasSnapResult : NSObject

/// Snap result when no snapping was attempted. The property wasSnappingAttempted will be NO
+ (instancetype)nullSnapResultWithManipulationConstraints:(DEManipulationConstraints)manipulationConstraints
                                      allGuidesConsidered:(NSArray<DESnappingGuide *> *)allGuidesConsidered;

/// Snap result when snapping was attempted. The property wasSnappingAttempted will be YES
+ (instancetype)snapResultWithAlignedRect:(CGRect)rect
                  manipulationConstraints:(DEManipulationConstraints)manipulationConstraints
                      allGuidesConsidered:(NSArray<DESnappingGuide *> *)allGuidesConsidered
                        guidesThatSnapped:(NSArray<DESnappingGuide *> *)guidesThatSnapped
                         snappedPositionX:(BOOL)snappedPositionX
                         snappedPositionY:(BOOL)snappedPositionY
                         snappedSizeWidth:(BOOL)snappedSizeWidth
                        snappedSizeHeight:(BOOL)snappedSizeHeight
                       snappedMinXToGuide:(nullable __kindof DESnappingGuide *)snappedMinXToGuide
                       snappedMinYToGuide:(nullable __kindof DESnappingGuide *)snappedMinYToGuide
                       snappedMidXToGuide:(nullable __kindof DESnappingGuide *)snappedMidXToGuide
                       snappedMidYToGuide:(nullable __kindof DESnappingGuide *)snappedMidYToGuide
                       snappedMaxXToGuide:(nullable __kindof DESnappingGuide *)snappedMaxXToGuide
                       snappedMaxYToGuide:(nullable __kindof DESnappingGuide *)snappedMaxYToGuide
                      snappedWidthToGuide:(nullable __kindof DESnappingGuide *)snappedWidthToGuide
                     snappedHeightToGuide:(nullable __kindof DESnappingGuide *)snappedHeightToGuide;

/// The initial list of guides considered
@property (nonatomic, readonly, copy) NSArray<__kindof DESnappingGuide *> *allGuidesConsidered;

/// Guides that affected the rect. This is a subset of alignedGuides
@property (nonatomic, readonly, copy) NSArray<__kindof DESnappingGuide *> *guidesThatSnapped;

/// The resulting rect after snapping it's position and size to guidesThatSnapped
@property (nonatomic, readonly, assign) CGRect alignedRect;

/// The constraints followed when snapping
@property (nonatomic, readonly, assign) DEManipulationConstraints manipulationConstraints;

@property (nonatomic, readonly, assign) BOOL snappedPositionX;
@property (nonatomic, readonly, assign) BOOL snappedPositionY;
@property (nonatomic, readonly, assign) BOOL snappedSizeWidth;
@property (nonatomic, readonly, assign) BOOL snappedSizeHeight;

/// Indicates whether snapping was actually attempted or not
@property (nonatomic, readonly, assign) BOOL wasSnappingAttempted;

@property (nullable, nonatomic, readonly, strong) __kindof DESnappingGuide *snappedMinXToGuide;
@property (nullable, nonatomic, readonly, strong) __kindof DESnappingGuide *snappedMinYToGuide;
@property (nullable, nonatomic, readonly, strong) __kindof DESnappingGuide *snappedMidXToGuide;
@property (nullable, nonatomic, readonly, strong) __kindof DESnappingGuide *snappedMidYToGuide;
@property (nullable, nonatomic, readonly, strong) __kindof DESnappingGuide *snappedMaxXToGuide;
@property (nullable, nonatomic, readonly, strong) __kindof DESnappingGuide *snappedMaxYToGuide;
@property (nullable, nonatomic, readonly, strong) __kindof DESnappingGuide *snappedWidthToGuide;
@property (nullable, nonatomic, readonly, strong) __kindof DESnappingGuide *snappedHeightToGuide;

@end

NS_ASSUME_NONNULL_END

#endif // DE_DECanvasGuidesModel_h
