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

#import <EditorLib/DEPasteboardComponentsFetcher.h>
#import <Model/DEPatchPasteboard.h>
#import <Model/DIdentifierMutableDictionary.h>

@class DEPastePatchInfo;
@class DEPatchContainer;
@class DEResourceInfo;
@class DEResourceManager;
@class DEValue;

@protocol DEPortValueReader;

NS_ASSUME_NONNULL_BEGIN

@interface DEPatchPasteboard (Utils)

/// This method is used to copy a selection of patches.
/// @param identifierSet a set with the patch identifiers that need to be copied.
/// @param composition in order to find all patches and dependencies (components)
/// @param container and Identifier for the container where we need to search the identifiers.
/// @param resourceManager to get all resources needed in the copy.
/// @param portValueReader the object to obtain all filtered dynamic port values needed in the copy.
/// @param staticPortValues all the static port values to filter the ones needed in the copy.
+ (nullable instancetype)patchPasteboardFromSelection:(NSSet<NSNumber *> *const)identifierSet
                                    componentsFetcher:(id<DEPasteboardComponentsFetcher>)componentsFetcher
                                      resourceManager:(DEResourceManager *const)resourceManager
                                      portValueReader:(id<DEPortValueReader>)portValueReader
                                         staticValues:(DIdentifierDictionary<DEValue *> *const)staticPortValues;

/// This method takes a paste info and returns its DEPatchPasteboard if it has one
/// If not, from the old denormalized data in the paste info, it generates a normalized DEPatchPasteboard
/// @param resourceDestination the folder where the resources will be paste to
+ (nullable instancetype)patchPasteboardFromPasteInfo:(DEPastePatchInfo *const)pasteInfo
                                  resourceDestination:(NSURL *)resourceDestination;

/// The Original Copy Information still has the old identifiers.
/// This method changes all needed identifiers to preserve the patch uniqueness.
/// It also checks if there might be invalid connections based on the new state of the container.
- (instancetype)prepareForPasteInContainer:(DEPatchContainer *const)container;

/// Returns a new instance of DEPatchPasteboard with the new resources.
/// @param resourceDestination is the final location where the resources will be pasted
- (instancetype)patchPasteboardByAddingResources:(NSArray<DEResourceInfo *> *)resources
                             resourceDestination:(NSURL *)resourceDestination;

@end

NS_ASSUME_NONNULL_END
