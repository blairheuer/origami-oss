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

#import <EditorModel/DEInsertionModel.h>

@class DEComposition;

NS_ASSUME_NONNULL_BEGIN

/**
 * Category for pretty printing insertion model information
 */
@interface DEInsertionModel (PrettyPrint)

/**
 * Returns a pretty-printed string representation of the insertion model
 * showing patches, components, and other key elements.
 *
 * @return A formatted string with insertion model details
 */
- (NSString *)prettyPrint;

/**
 * Returns a pretty-printed string representation of the insertion model
 * showing patches, components, and other key elements. For local component instances,
 * shows detailed internal hierarchy and patches from their component definitions.
 *
 * @param composition The composition to look up component definitions from
 * @return A formatted string with insertion model details
 */
- (NSString *)prettyPrintWithComposition:(nullable DEComposition *)composition;

@end

NS_ASSUME_NONNULL_END
