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

#import <Model/DEPatchModel.h>
#import <Model/DEValue.h>

NS_ASSUME_NONNULL_BEGIN

@interface DEPatchContainer (ComponentMutations)

/**
 This generate a new component input based on the input port, creates splitter
 and creates a connection between the component input port to the splitter
 Component Input Port -> Splitter
 NB: The new input port created is always ensured to have a unique port tag

 @param Port The port that you would like to copy to generate a new input port
 @param atPosition The bounds of the parent to align to
 @param componentPublishedPort The component port that was created to expose the port you want to publish
 @param publishedSplitterPatch The splitter that was created to publish the port
 @return Mutated DEPatchContainer with new port, splitter patch and connection
 */
- (instancetype)modelByAddingComponentPort:(DEPortModel *)port
                                atPosition:(CGPoint)insertPosition
                                   isInput:(BOOL)isInput
                    componentPublishedPort:(DEPortModel **_Nullable)componentPublishedPort
                    publishedSplitterPatch:(DEBuiltinInstance **_Nullable)splitterPatch;

/**
 This will publish an existing port of a subpatch in the component, and as a result, it will do the following:
 - Create a new component port, splitter, and connections
 - Connects the component port to the splitter
 - Connects splitter to the port you are trying to publish
 For publishing input port: Component Input Port -> Splitter -> Publishing Port
 For publishing output port: Component Publishing Port -> Splitter -> Component Output Port
 NB: The new output port created is always ensured to have a unique port tag

 @param publishingPort The port that you want to publish that exists in any of the subpatches of the component
 @param publishingPatch The patch which the publish port belongs to
 @param publishedPortName This is to name the published port
 @param publishedPortTag The tag to be used on the published port
 @param atPosition The insertation position of the published splitter patch
 @param isInput Whether the port you want to publish is an input or output port
 @param componentPublishedPort The component port that was created to expose the port you want to publish
 @param publishedSplitterPatch The splitter that was created to publish the port
 @return Mutated DEPatchContainer which has the new port, connections and splitter
 */
- (instancetype)modelByPublishingPort:(DEPortModel *)publishingPort
                      publishingPatch:(DEPatchInstance *)publishingPatch
                     defaultPortValue:(DEValue *)defaultPortValue
                    publishedPortName:(NSString *)publishedPortName
                     publishedPortTag:(DEIdentifier)publishedPortTag
                           atPosition:(CGPoint)insertPosition
                              isInput:(BOOL)isInput
               componentPublishedPort:(DEPortModel **__nullable)componentPublishedPort
               publishedSplitterPatch:(DEBuiltinInstance **__nullable)splitterPatch;

/**
 Checks for any other ports with the same tag.
 */
- (BOOL)isPortTagUnique:(DEIdentifier)tag isInput:(BOOL)isInput;

@end
NS_ASSUME_NONNULL_END
