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

#ifndef DE_DECanvasLayerModel_h
#define DE_DECanvasLayerModel_h

#import <Foundation/Foundation.h>

#import <Model/DEPatchModel.h>

NS_ASSUME_NONNULL_BEGIN

@class DECanvasProperty;
@class DEPortBindingsState;

@interface DECanvasLayerModel : NSObject

/*
 Represents how this layer behaves in the canvas. Each property that can be controlled is represented
 */
+ (instancetype)modelWithLayerPatch:(DEPatchInstance *)patch
                      bindingsState:(nullable DEPortBindingsState *)bindingsState;

#pragma mark - Property Arrays

@property (nullable, nonatomic, readonly) NSArray<DECanvasProperty *> *canvasProperties;
@property (nullable, nonatomic, readonly) NSArray<DECanvasProperty *> *textProperties;

/* Properties */

#pragma mark - Core Properties

@property (nonatomic, readonly) DEPatchInstance *patch;
@property (nonatomic, readonly) DEIdentifier identifier;
@property (nullable, nonatomic, readonly) DECanvasProperty *enabledProperty;

#pragma mark - Position/Size

@property (nullable, nonatomic, readonly) DECanvasProperty *positionProperty;
@property (nullable, nonatomic, readonly) DECanvasProperty *positionTypeProperty;
@property (nullable, nonatomic, readonly) DECanvasProperty *anchorProperty;
@property (nullable, nonatomic, readonly) DECanvasProperty *sizeProperty;

#pragma mark - Transform Properties

@property (nullable, nonatomic, readonly) DECanvasProperty *pivotProperty;
@property (nullable, nonatomic, readonly) DECanvasProperty *scaleProperty;
@property (nullable, nonatomic, readonly) DECanvasProperty *rotationProperty;

#pragma mark - Appearance

@property (nullable, nonatomic, readonly) DECanvasProperty *opacityProperty;
@property (nullable, nonatomic, readonly) DECanvasProperty *cornerRadiusProperty;
@property (nullable, nonatomic, readonly) DECanvasProperty *foregroundColorProperty;
@property (nullable, nonatomic, readonly) DECanvasProperty *backgroundColorProperty;
@property (nullable, nonatomic, readonly) DECanvasProperty *strokeColorProperty;
@property (nullable, nonatomic, readonly) DECanvasProperty *strokeWidthProperty;

#pragma mark - Text

@property (nullable, nonatomic, readonly) DECanvasProperty *textStyleProperty;
@property (nullable, nonatomic, readonly) DECanvasProperty *designSystemProperty;
@property (nullable, nonatomic, readonly) DECanvasProperty *textProperty;
@property (nullable, nonatomic, readonly) DECanvasProperty *fontNameProperty;
@property (nullable, nonatomic, readonly) DECanvasProperty *fontSizeProperty;
@property (nullable, nonatomic, readonly) DECanvasProperty *lineHeightProperty;
@property (nullable, nonatomic, readonly) DECanvasProperty *paragraphSpacingProperty;
@property (nullable, nonatomic, readonly) DECanvasProperty *characterSpacingProperty;
@property (nullable, nonatomic, readonly) DECanvasProperty *textAlignmentProperty;
@property (nullable, nonatomic, readonly) DECanvasProperty *textVerticalAlignmentProperty;
@property (nullable, nonatomic, readonly) DECanvasProperty *textDecoratorProperty;
@property (nullable, nonatomic, readonly) DECanvasProperty *textTransformProperty;
@property (nullable, nonatomic, readonly) DECanvasProperty *textAttributesProperty;
@property (nullable, nonatomic, readonly) DECanvasProperty *textAttributesOverridesProperty;

#pragma mark - Layout

@property (nullable, nonatomic, readonly) DECanvasProperty *layoutEnabledProperty;
@property (nullable, nonatomic, readonly) DECanvasProperty *layoutDirectionProperty;
@property (nullable, nonatomic, readonly) DECanvasProperty *layoutAlignmentProperty;
@property (nullable, nonatomic, readonly) DECanvasProperty *layoutMarginProperty;
@property (nullable, nonatomic, readonly) DECanvasProperty *layoutPaddingProperty;
@property (nullable, nonatomic, readonly) DECanvasProperty *layoutSpacingProperty;
@property (nullable, nonatomic, readonly) DECanvasProperty *layoutWithCapHeightBaselineProperty;

- (BOOL)isEqualToCanvasLayerModel:(DECanvasLayerModel *)other;

@end

NS_ASSUME_NONNULL_END

#endif // DE_DECanvasLayerModel_h
