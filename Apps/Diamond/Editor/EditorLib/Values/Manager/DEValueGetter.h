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

@class DEPatchInstance;
@class DEPortBindingModel;
@class DEPortModel;
@class DEValue;

NS_ASSUME_NONNULL_BEGIN

@protocol DEValueGetterDataSource
- (DEValue *)valueGetterPortValueForPort:(DEPortModel *)port;
@end

D_FINAL_CLASS
@interface DEValueGetter : NSObject
D_INIT_AND_NEW_UNAVAILABLE

/**
 Reads a port value, either the whole port value (pass NSNotFound for component) or a component.
 If the port is bound then the following will happen:
 - Whole port binding: read from the right canvas state port for the binding (may travel upstream to find a port to read)
 - Components bound: If reading the whole port this will coalesce component values from multiple ports into the layer port type

 @param dataSource A data source to help read the raw port values
 @param port The port to read
 @param patch The patch owning the port
 @param component The component, or NSNotFound for whole port
 @param bindingModel The binding model or nil if no binding exists for this port
 @param canvasState The state to read the value in
 @return An instance of the value getter which can read a port value
 */
+ (instancetype)getterWithDataSource:(id<DEValueGetterDataSource>)dataSource
                                port:(DEPortModel *)port
                               patch:(DEPatchInstance *)patch
                           component:(NSUInteger)component
                             binding:(nullable DEPortBindingModel *)bindingModel
                         canvasState:(DEIdentifier)canvasState;

/**
 Use this to get the value
 */
@property (nonatomic, readonly) DEValue *value;

@end

NS_ASSUME_NONNULL_END
