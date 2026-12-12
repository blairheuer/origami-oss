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

#import <unordered_map>

#import <Foundation/Foundation.h>

#import <Model/DEIdentifier.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

@class DEComponent;
@class DEComposition;
@class DEInsertionModel;
@class DEPatchEditorData;
@class DEPortModel;

D_FINAL_CLASS

/// This class is a wrapper on DEComponent.
/// The main use case is on the ComponentPopoverMutationController.
///
/// Why using this instead of using directly a DEComponent?
/// This Model exposes only the needed areas needed for Component mutation, leaving less things exposed that are not needed.
/// but the most important part is regarding the handling of inputs and outputs.
/// All the mutations on ports are based on the visible ports, when a component has hidden ports, many of the operations have weird bugs
/// instead of adding a custom case for each part that access ports from the full model
/// this wrapper allows the Mutation Controller to handle things more transparently by making all the ports mutations without caring for the hidden ports
/// but internally keeping the needed hidden ports.
@interface DEEditableComponentWrapper : NSObject
D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithWithComponent:(DEComponent *)component
                 customInsertionModel:(nullable DEInsertionModel *)insertionModel NS_DESIGNATED_INITIALIZER;

/// This method returns an initialized insertionModel with the current patch as the component from the wrapper.
/// We want to avoid to expose directly the DEComponent in this instance as much as possible.
- (DEInsertionModel *)insertionModelFromCurrentComponent;

@property (nonatomic, readonly) NSString *name;

/// Accessing the visible inputs from the underlying component.
@property (nonatomic, readonly) NSArray<DEPortModel *> *visibleInputs;
/// Accessing the visible outputs from the underlying component.
@property (nonatomic, readonly) NSArray<DEPortModel *> *visibleOutputs;

@property (nonatomic, readonly) DEPatchEditorData *editorData;

@property (nonatomic, readonly) BOOL isVirtualLayer;
@property (nonatomic, readonly) BOOL isLayer;
@property (nonatomic, readonly) DEIdentifier identifier;

/// Receives a new visible inputs and creates a new Editable wrapper with the updated component. This method takes care of the hidden inputs.
- (instancetype)modelWithVisibleInputs:(NSArray<DEPortModel *> *)inputs;
/// Receives a new visible outputs and creates a new Editable wrapper with the updated component. This method takes care of the hidden outputs.
- (instancetype)modelWithVisibleOutputs:(NSArray<DEPortModel *> *)outputs;
- (instancetype)modelByApplyingEditorData:(DEPatchEditorData *)editorData;
- (instancetype)modelByChangingName:(NSString *)name composition:(DEComposition *)composition;

/**
 This generate a new component input based on the input port, creates splitter
 and creates a connection between the component input port to the splitter
 Component Input Port -> Splitter
 NB: The new input port created is always ensured to have a unique port tag

 @param Port The port that you would like to copy to generate a new input port
 @param atPosition The bounds of the parent to align to
 @return Mutated DEPatchModel with new port, splitter patch and connection
 */
- (instancetype)modelByAddingComponentPort:(DEPortModel *)port atPosition:(CGPoint)insertPosition isInput:(BOOL)isInput;

/**
 This generate a generic new component output, creates splitter
 and creates a connection between the splitter to new component output port.
 Splitter -> Component Ouput Port
 NB: The new output port created is always ensured to have a unique port tag

 @param atPosition The bounds of the parent to align to
 @return Mutated DEPatchModel with new port, splitter patch and connection
 */
- (instancetype)modelByAddingComponentNewOutputAtPosition:(CGPoint)insertPosition;

- (instancetype)syncBindingPatch:(DEPortModel *)newPort;

/**
 Deletes port on a container and removes the binding patch for it.

 @param portModel The port model on the container to remove.
 @return The new container with the port and binding removed.
 */
- (instancetype)modelByDeletingPortAndPublishedPatch:(DEPortModel *)portModel;

@end

NS_ASSUME_NONNULL_END
