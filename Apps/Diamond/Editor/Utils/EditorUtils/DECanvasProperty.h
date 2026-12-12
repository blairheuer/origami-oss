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

#import <Foundation/Foundation.h>

#import <Model/DETypeInfo.h>

@class DEPortBindingModel;
@class DEPortModel;
@class DETypeInfo;
@class DEValue;

NS_ASSUME_NONNULL_BEGIN

/**
 Used to describe the axis that a property will represent. If Auto then this will be deduced based on the layer port type
 */
typedef NS_ENUM(NSUInteger, DECanvasAxis) {
  DECanvasAxisAuto = NSNotFound,
  DECanvasAxisHorizontal = 0,
  DECanvasAxisVertical = 1,
  // We don't really support these right now but they are here for consistency
  DECanvasAxisDepth = 2,
  DECanvasAxisW = 3,
};

/**
 Represents a property in canvas, which wraps a layer port + binding and has some additional information for canvas.
 This class could be augmented with more information in the future such as how to show controls for editing the property etc.
 */
@interface DECanvasProperty : NSObject

/**
 Creates a new property with the axis set to auto

 @param layerPort The layer port backed by this property
 @param bindingModel The binding model for this layer port (if one exists)
 @return A new property model for the specified layer port
 */
+ (instancetype)propertyForLayerPort:(DEPortModel *)layerPort bindingModel:(nullable DEPortBindingModel *)bindingModel;

/**
 Creates a new property with the axis stated

 @param layerPort The layer port backed by this property
 @param bindingModel The binding model for this layer port (if one exists)
 @param axis The axis that this property represents. This will assert if auto is passed here, use the constructor above instead
 @return A new property model for the specified layer port
 */
+ (instancetype)propertyForLayerPortComponent:(DEPortModel *)layerPort
                                 bindingModel:(nullable DEPortBindingModel *)bindingModel
                                         axis:(DECanvasAxis)axis;

@property (nonatomic, readonly, assign) DECanvasAxis axis;
@property (nonatomic, readonly) DEValueType propertyType;
@property (nonatomic, readonly, copy) DEPortModel *layerPort;
@property (nonatomic, readonly, strong) DEPortBindingModel *bindingModel;

#pragma mark - Axis Info

- (BOOL)affectsAxis:(DECanvasAxis)axis;

/**
 Convert between an axis and an explicit component value.
 This will assert if auto is passed for the axis as that doesn't map to a component!

 @param axis The axis to get the component from
 @return A component that can be read/written for this axis
 */
- (NSUInteger)componentForAxis:(DECanvasAxis)axis;

#pragma mark - Conversions

/**
 Attempts to convert the passed in value from the current backing type to the type specified.
 This may involve widening the number of components or grabbing the right component based on our axis
 The return value (if not nil) is guaranteed to be the same type as the value type passed in

 @param value The value to convert
 @param type The expected output type
 @return A new value, or nil if no conversion is possible between the type passed in and our backing type
 */
- (nullable DEValue *)convertValue:(DEValue *)value toType:(DETypeInfo *)type;

/**
 This converts the passed in value to a value that matches the type of this property.
 If the passed value has multiple components but this type only contains one then the appropriate component will be used
 If the passed value has less components than our type then it will be widened into our type

 @param value The value to convert
 @return A value, which may be the original passed in value
 */
- (DEValue *)valueForPropertyFromValue:(DEValue *)value;

@end

NS_ASSUME_NONNULL_END
