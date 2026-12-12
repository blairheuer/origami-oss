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

#import <Model/DEIdentifier.h>
#import <Model/DIdentifierMutableDictionary.h>

NS_ASSUME_NONNULL_BEGIN

@class DEPatchInstance;
@class DEPortBindingModel;
@class DEPortModel;
@class DEValue;

@protocol DEValueSetterDelegate;

D_FINAL_CLASS
@interface DEValueSetter : NSObject
D_INIT_AND_NEW_UNAVAILABLE

/**
 Creates a new value setter with enough information to set values in the correct place.

 @param delegate The delegate responsible for commiting values when written
 @param bindingDataSource If a binding can/should be created then the binding data source is responsible
 @param port The port to set a value on
 @param patch The patch that owns the port
 @param component The component to set, or NSNotFound for the whole port
 @param wholePortValue The current whole port value, which is needed in some cases to merge component values
 @param canvasState The state to set this value in
 @param binding An optional binding model
 @return A value setter with a method to -setValue: where you can write the value
 */
+ (DEValueSetter *)setterWithDelegate:(id<DEValueSetterDelegate>)delegate
                           targetPort:(DEPortModel *)port
                                patch:(DEPatchInstance *)patch
                            component:(NSUInteger)component
                       wholePortValue:(DEValue *)wholePortValue
                          canvasState:(DEIdentifier)canvasState
                         bindingModel:(nullable DEPortBindingModel *)binding;

/**
 Main setter method - call this to set a value.
 If this writer was created for a whole port but you're passing a component value here then an error will be raised
 If this writer was created for a component but you're trying to set a vector value an error will be raised

 In the future we could have explicit APIs for this functionality (e.g. -writeWholePortValueWithComponentValue:(DEValue *)value component:(NSUInteger)component)
 but it would need to read the whole port value first, merge the component and then write it. This is currently left to the callsite but discouraged

 @param value The value to write to
 @param range The range to apply this value for, for things like attributed text. Pass DEMaxRange for no range
 */
- (void)setValue:(DEValue *)value range:(NSRange)range;

@end

/**
 The delegate has a single callback to actually apply a port value. This may be called multiple times if this port is backed by other ports
 which can happen based on bindings etc.
 */
@protocol DEValueSetterDelegate

- (void)valueSetter:(DEValueSetter *)setter
        writePortValue:(DEValue *)value
                  port:(DEPortModel *)port
                 patch:(DEPatchInstance *)patch
  editingPortComponent:(NSUInteger)editingPortComponent
                 range:(NSRange)range;

/*
 Returns the existing static values. This is done so we can get the textAttributes for a port and update it when a text-related port is written to.
 */
- (DIdentifierDictionary<DEValue *> *)staticPortValues;

@end

NS_ASSUME_NONNULL_END
