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

#import <Utils/DPair.h>

@class DEPatchInstance;
@class DEPatchLibrary;
@class DEPatchLibraryMain;
@class DEPatchSuggestionModel;
@class DEPortModel;

NS_ASSUME_NONNULL_BEGIN

/**
 A patch suggestions provider is an object that is able to take in information about the current patch selection
 and provide a list of patch suggestions to connect based on the input selection
 */
@protocol DEPatchSuggestionsProvider <NSObject>

/**
 * Suggests a list of patches that can be connected to selected patch instance and/or its selected port
 *
 * The suggestions use a variety of considerations such as:
 * - the type variant of the selected patch instance
 * - the input or output port type, subtype and/or tag
 * - how frequently the suggested patch has been connected to the patch instance in other compositions
 *
 * NOTE: If no input or output port is selected, please use `getBestOutputPortToConnectToPatchInstance: inputPatchPrototype:` once a suggested
 * patch has been selected and inserted.
 * Doing so will also find a suggested output port on the existing patch instance
 *
 * @param selectedPatch The currently selected patch by which the query will depend on, if one is selected. This cannot be nil
 * @param selectedInputPort The currently selected input port on the selected patch instance, if one is selected
 * @param selectedOutputPort The currently selected output port on the selected patch instance, if one is selected
 * @param searchFilter The search text provided from the search bar in the Patch Picker popover view
 *
 * @return an array of models indicating the suggestions
 */
- (NSArray<DEPatchSuggestionModel *> *)suggestionsFromSelectedPatch:(nullable DEPatchInstance *)selectedPatch
                                                  selectedInputPort:(nullable DEPortModel *)selectedInputPort
                                                 selectedOutputPort:(nullable DEPortModel *)selectedOutputPort
                                                   withSearchFilter:(NSString *)searchFilter
                                                       usingLibrary:(DEPatchLibrary *)library;

/**
 * Using two connected patch instances, this function returns suggested patches that can be inserted between them
 *
 * For example:
 * If a Loop Builder and a Loop Select are connected:
 * Loop Builder -> Loop Select
 * ...this function may return an Option Picker as a suggestion to be placed in between those two
 * Loop Builder -> Option Picker -> Loop Select
 *
 * The .first property of the connectedPatches argument represents the outputPatch and the .second represents the inputPatch
 * Same applies for connectedPorts argument: the .first property is output port within the output patch while the .second property is the input port within th einput patch
 *
 * @param connectedPatches A pair of existing patches that are already connected in the patch graph
 * @param connectedPorts A pair of connected output and input ports
 * @param searchFilter The search text provided from the search bar in the Patch Picker popover view
 *
 * @return An array of models to represent the suggestion
 */
- (NSArray<DEPatchSuggestionModel *> *)
  suggestionsBetweenConnectedPatches:(DPair<DEPatchInstance *, DEPatchInstance *> *)connectedPatches
                   andConnectedPorts:(DPair<DEPortModel *, DEPortModel *> *)connectedPorts
                    withSearchFilter:(NSString *)searchFilter
                        usingLibrary:(DEPatchLibrary *)library;

/**
 * Gets the tag of the best output port on the inserted output patch main
 *
 * Use the selected input port and the suggested output port to override the DEInsertionModel+Mutations in order to create a more intuitive DEConnectionModel
 *
 * If a suggested port could not be found, this function returns nil
 *
 * This works by querying for similar scenarios where the same output and input patches have been connected via the selected input port
 * Then looks for the other side of the connection model (i.e, the output port by which the selected input port was connected to)
 *
 * The returned port can be nil if no results are returned from the query
 *
 * @param outputPatch The selected output patch main from Patch Picker
 * @param inputPatch the existing input patch instance, from which an output port will be suggested to connect to
 * @param selectedInputPort The currently selected input port on the patch instance
 * @param suggestion The suggestion model that was provided and selected from one of the methods above
 *
 * @return The tag of the best output port on the inserted output patch main. Returns nil if suggestions could not be found
 */
- (nullable NSNumber *)suggestedOutputPortTagOnOutputPatch:(DEPatchLibraryMain *)outputPatch
                                     toConnectToInputPatch:(DEPatchInstance *)inputPatch
                                         selectedInputPort:(DEPortModel *)selectedInputPort
                                                suggestion:(DEPatchSuggestionModel *)suggestion;

/**
 * Gets the tag of the best input port on the inserted input patch main
 *
 * Use the selected output port port and the suggested input port to override the DEInsertionModel+Mutations in order to create a more intuitive DEConnectionModel
 *
 * If a suggested port could not be found, this function returns nil
 *
 * This works by querying for similar scenarios where the same output and input patches have been connected via the selected output port
 * Then looks for the other side of the connection model (i.e, the input port by which the selected output port was connected to)
 *
 * The returned port can be nil if no results are returned from the query
 *
 * @param inputPatch The selected input patch main from Patch Picker
 * @param outputPatch the existing output patch instance, from which an input port will be suggested to connect to
 * @param selectedOutputPort The currently selected output port on the patch instance
 * @param suggestion The suggestion model that was provided and selected from one of the methods above
 *
 * @return The tag of the best output port on the inserted output patch main. Returns nil if suggestions could not be found
 */
- (nullable NSNumber *)suggestInputPortTagOnInputPatch:(DEPatchLibraryMain *)inputPatch
                                toConnectToOutputPatch:(DEPatchInstance *)outputPatch
                                    selectedOutputPort:(DEPortModel *)selectedOutputPort
                                            suggestion:(DEPatchSuggestionModel *)suggestion;
/**
 * Attempts to find a pair of suggested ports by which the two patches should be connected to
 *
 * Use the suggested output and input port and override the DEInsertionModel+Mutations with those ports.
 * Also, this function assumes there were no ports selected on the patch instance. Therefore, the results will find input ports on the selected/inserted patch main
 *
 * If a pair uggested ports could not be found, this function returns nil
 *
 * This works by querying for similar scenarios where the same output and input patches have been connected via the selected input port
 * Then looks for the other side of the connection model (i.e, the output port by which the selected input port was connected to)
 *
 * The returned port can be nil if no results are returned from the query
 *
 * @param outputPatchInstance the existing output patch instance
 * @param inputPatchMain The selected input patch main from Patch main
 * @param selectedInputPort The currently selected input port on the patch instance
 * @param suggestion The suggestion model that was provided and selected from one of the methods above
 *
 * @return A DPair object of the two suggested ports to connect to. The .first property is the suggested output port on the output patch instance and the .second property is the suggested input port on the input patch instance
 */
- (nullable DPair<NSNumber *, NSNumber *> *)suggestPortTagsForOutputPatch:(DEPatchInstance *)outputPatch
                                                    connectedToInputPatch:(DEPatchLibraryMain *)inputPatch
                                                               suggestion:(DEPatchSuggestionModel *)suggestion;

@end

NS_ASSUME_NONNULL_END
