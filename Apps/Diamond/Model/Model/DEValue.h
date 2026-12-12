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

#import <objc/message.h>

#import <Foundation/Foundation.h>

#import <Common/DPlatformDefines.h>

#if TARGET_OS_OSX
#import <AppKit/AppKit.h>
#endif

#import <Model/DEIdentifier.h>
#import <Model/DETextAttributesModel.h>
#import <Model/DEValueType.h>
#import <diamond/foundation/types.h>
#import <diamond/foundation/value.h>

@class DEPatchIndexPathModel;
@class DEPathModel;
@class DETextAttributesModel;
@class DETypeInfo;

@interface DEValue : NSObject <NSCopying>

+ (instancetype)valueWithFloat:(DEFloat)value;
+ (instancetype)valueWithFloatVec2:(DEFloatVec2)value;
+ (instancetype)valueWithFloatVec3:(DEFloatVec3)value;
+ (instancetype)valueWithFloatVec4:(DEFloatVec4)value;
+ (instancetype)valueWithInteger:(DEInteger)value;
+ (instancetype)valueWithBool:(DEBool)value;
+ (instancetype)valueWithPulse:(DEBool)value;
+ (instancetype)valueWithImage:(DEOpaque)opaque;
+ (instancetype)valueWithVideo:(DEOpaque)opaque;
+ (instancetype)valueWithSound:(DEOpaque)opaque;
+ (instancetype)valueWithKeyframes:(DEOpaque)opaque;
+ (instancetype)valueWithPhotoLibraryAsset:(DEOpaque)opaque;
+ (instancetype)valueWithSparkEffect:(DEOpaque)opaque;
+ (instancetype)valueWithLottieAnimation:(DEOpaque)opaque;
+ (instancetype)valueWith3DModel:(DEOpaque)opaque;
+ (instancetype)valueWithPath:(DEPathModel *)pathModel;
+ (instancetype)valueWithPatchIndexPath:(DEPatchIndexPathModel *)patchIndexPathModel;
+ (instancetype)valueWithTextAttributes:(DETextAttributesModel *)textAttributes;
+ (instancetype)valueWithString:(NSString *)string;
#if TARGET_OS_OSX
+ (instancetype)valueWithColor:(DRColor *)color;
+ (instancetype)valueWithColorSRGBComponents:(DEFloatVec4)value;
+ (instancetype)valueWithGradientColor:(const diamond::engine::GradientColor &)gradientColor;
#endif
+ (instancetype)valueWithUnstructured:(id)unstructured;
+ (instancetype)valueWithDataFileForOpaque:(DEOpaque)opaque;
+ (instancetype)valueWithScriptForOpaque:(DEOpaque)opaque;
+ (instancetype)valueWithDimension:(const diamond::engine::Dimension &)dimension;
+ (instancetype)valueWithDimensionVec2:(const diamond::engine::DimensionVec2 &)dimensionVec2;
+ (instancetype)valueWithSpacing:(const diamond::engine::Spacing &)spacing;
+ (instancetype)valueWithSpacingVec2:(const diamond::engine::SpacingVec2 &)spacingVec2;
+ (instancetype)valueWithRawData:(const diamond::engine::RawData &)rawData;

- (instancetype)valueWithTypeInfo:(DETypeInfo *)typeInfo;

/// Returns a value with the specified source port identifier. Returns self if already set as sourcePortID.
- (instancetype)valueWithSourcePortID:(DEIdentifier)sourcePortID;

// Multiple selection/auto value helpers

/**
 Returns a value that displays a string such as "Mixed" when multiple values are selected

 @param componentCount We can't always show the full text so in some cases we change what this value is based on how many components we are showing
 @return A DEValue that can be used to display a "mixed" state value in the inspector
 */
+ (instancetype)mixedSelectionValueWithComponentCount:(NSUInteger)componentCount;

/**
 If a value can't be changed in the inspector (e.g. if a position is controlled by layout) then we should show this value

 @return A DEValue that can be used to display an Origami controlled value state in the inspector
 */
+ (instancetype)origamiControlledValue;

/**
 You can use this value to signal to parts of the UI that the value is actually null.
 In the inspector this should show blank fields
 */
+ (instancetype)nullValue;

@property (nonatomic, readonly, assign) DEValueType type;
@property (nonatomic, readonly, assign) DEValueSubtype subtype;
@property (nonatomic, readonly, assign) NSUInteger numberOfComponents;

/// The port from which this value first came.
@property (nonatomic, readonly, assign) DEIdentifier sourcePortID;

/// Creates a new DEValue with the underlying engine Value.
+ (instancetype)valueWithEngineValue:(diamond::engine::Value)engineValue;

/// The underlying engine Value for this DEValue.
- (const diamond::engine::Value &)engineValue;

- (DEFloat)floatValue;
- (DEFloatVec2)floatVec2Value;
- (DEFloatVec3)floatVec3Value;
- (DEFloatVec4)floatVec4Value;
#if TARGET_OS_OSX
- (NSColor *)colorValue;
#endif
- (DEInteger)integerValue;
- (DEBool)boolValue;
- (DEOpaque)opaqueValue;
/// Returns value as identifier, preferring normalized main identifier.
- (DEIdentifier)identifierValue;
/// Returns value as identifier, preferring denormalized instance identifier.
- (DEIdentifier)identifierLegacyValue;
- (diamond::engine::Dimension)dimensionValue;
- (diamond::engine::DimensionVec2)dimensionVec2Value;
- (diamond::engine::Spacing)spacingValue;
- (diamond::engine::SpacingVec2)spacingVec2Value;
- (diamond::engine::RawData)rawDataValue;
- (DEPathModel *)pathValue;
- (DEPatchIndexPathModel *)patchIndexPathValue;
- (DETextAttributesModel *)textAttributesValue;
- (NSString *)stringValue;
- (id)unstructured;
- (diamond::engine::GradientColor)gradientColorValue;

/*
 These methods are for value types that have multiple values, such as DimensionVec2 or FloatVec2 etc.
 We reference the subvalue as a DEValue so that complex data types can grab the correct primitive type rather than
 assuming components are always DEFloat. -valueForComponentIndex can return nil if the value doesn't support sub values
 or if an index was out of bounds
 */
- (instancetype)valueForComponentIndex:(NSUInteger)component;
- (instancetype)valueForComponentIndex:(NSUInteger)component asType:(DEValueType)type;
- (instancetype)valueBySettingComponent:(NSUInteger)component toValue:(DEValue *)subValue;

- (DEValue *)valueByAddingTextAttribute:(DEValue *)value
               currentTextAttributesMap:(NSDictionary<NSNumber *, DEValue *> *)currentTextAttributesMap
                                 forTag:(DEIdentifier)tag
                                onRange:(NSRange)range;

- (DEValue *)valueByUpdatingRange:(NSRange)range
         currentTextAttributesMap:(NSDictionary<NSNumber *, DEValue *> *)currentTextAttributesMap
                           action:(DETextAttributeAction)action;

// Equal iff types match and values match
- (BOOL)isEqualToDEValue:(DEValue *)other;

- (BOOL)isNull;

@end
