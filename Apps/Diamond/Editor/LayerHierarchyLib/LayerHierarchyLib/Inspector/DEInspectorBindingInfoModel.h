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

#import <Utils/DDefines.h>

@class DECanvasStateModel;
@class DEPortBindingModel;
@class DEPortBindingsState;

using DEInspectorBindingMap = NSDictionary<NSNumber *, DEPortBindingModel *>;

/**
 This model is to help answer binding questions for multiple selection.
 */
D_FINAL_CLASS
@interface DEInspectorBindingInfoModel : NSObject
D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithBindingsByPortId:(DEInspectorBindingMap *)bindings
                           bindingsState:(DEPortBindingsState *)bindingsState
                             canvasState:(DECanvasStateModel *)canvasState
                             isDelegated:(BOOL)isDelegated;

/**
 This returns true if the binding is a whole port binding for the passed in canvas state
 */
@property (nonatomic, readonly) BOOL isBoundToEntirePort;

/**
 This returns true if the whole port OR any component is bound for the passed in canvas state
 */
@property (nonatomic, readonly) BOOL isBound;

/**
 This returns true if the port value is delegated to a component virtual sublayer port.
 */
@property (nonatomic, readonly) BOOL isDelegated;

/**
 Returns true or false based on if the specified component is bound in the current canvas state.
 This should only be checked if isBoundToEntirePort returns false.

 @param component The component to check. This should be smaller than DEMaxComponentCount
 @return True or false depending on if this component is bound
 */
- (BOOL)isComponentBound:(NSUInteger)component;

@end
