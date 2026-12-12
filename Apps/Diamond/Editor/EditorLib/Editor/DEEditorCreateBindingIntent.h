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
#import <Utils/DDefines.h>

@class DECanvasStateModel;
@class DEInsertionModel;
@class DEPatchInstance;
@class DEPortBindingModel;
@class DEPortBindingsState;
@class DEPortModel;

NS_ASSUME_NONNULL_BEGIN

/**
 This is a helper to represent the intent of creating a binding, but also answers questions such as if the binding already exists.
 */
D_FINAL_CLASS
@interface DEEditorCreateBindingIntent : NSObject
D_INIT_AND_NEW_UNAVAILABLE

@property (nonatomic, readonly, strong) DEPortModel *portModel;
@property (nonatomic, readonly, strong) DEPatchInstance *patch;
@property (nonatomic, readonly, assign) NSUInteger component;
@property (nonatomic, readonly, strong) DEPortBindingsState *bindingsState;
@property (nonatomic, readonly, strong) DEPortBindingModel *bindingModel;
@property (nonatomic, readonly, strong) DEInsertionModel *currentInsertionModel;
@property (nullable, nonatomic, readonly, strong) DECanvasStateModel *canvasState;

/**
 Returns a new create binding intent. Use this to specify an intent of creating a binding and then use the resulting object
 to either verify that a previous binding already exists or return an insertion model with the binding mutation applied

 @param portModel The layer port to bind to
 @param patch The layer patch that owns the port
 @param component The component to bind or NSNotFound for the whole port - e.g. to just bind X you would pass 0 here for a Vector port
 @param bindingsState The current bindings state of the document
 @param currentInsertionModel The current container insertion model to mutate if we commit this intent
 @param canvasState The canvas state to create the binding inside of
 @return A new instance that can be used to either verify the binding or commit to creating a new one
 */
+ (instancetype)intentWithLayerPort:(DEPortModel *)portModel
                              patch:(DEPatchInstance *)patch
                          component:(NSUInteger)component
                  portBindingsState:(DEPortBindingsState *)bindingsState
              currentInsertionModel:(DEInsertionModel *)currentInsertionModel
                        canvasState:(nullable DECanvasStateModel *)canvasState;

// If you want to connect to a custom port you can do so by setting these
@property (nonatomic, assign) DEIdentifier connectToPort;
@property (nonatomic, assign) DEIdentifier connectToPatch;

#pragma mark - Verification of Existing Binding

/**
 Use this to check if the binding already exists. If it does you can also get an insertion model to simply focus the binding
 */
@property (nonatomic, readonly) BOOL bindingAlreadyExists;

/**
 @return The identifier of the binding patch.
 */
@property (nonatomic, readonly, assign) DEIdentifier bindingPatchIdentifier;

@end

NS_ASSUME_NONNULL_END
