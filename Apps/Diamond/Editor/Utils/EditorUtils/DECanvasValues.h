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

#import <EditorUtils/DECanvasProperty.h>
#import <Model/DEIdentifier.h>

@class DECanvasProperty;
@class DEValue;

/**
 Helper protocol for reading/writing values in canvas. This will just resolve down into actual calls to set values and is basically an
 interop between PortValues APIs <-> DECanvasProperty
 */
@protocol DECanvasValues <NSObject>

#pragma mark - Getters

/**
 Read a value from a canvas property model. If the model backs the whole port then this will return that value
 otherwise it will be JUST the component value for the represented axis.

 @param property The property to read
 @return Either the whole port value or the component value for the axis, depending on what the property represents
 */
- (DEValue *)valueForCanvasProperty:(DECanvasProperty *)property;

#pragma mark - Setters

/**
 Sets a value for a property. The value should be JUST the component value if the property doesn't back the entire port

 @param value The value to set
 @param property The property to set the value on
 */
- (void)setValue:(DEValue *)value forCanvasProperty:(DECanvasProperty *)property;

/**
 Same as above but can set the property on a specified range. This is for primarily used text attributes

 @param value The value to set
 @param property The property to set the value on
 @param range The range to apply the value to
 */
- (void)setValue:(DEValue *)value forCanvasProperty:(DECanvasProperty *)property range:(NSRange)range;

@end
