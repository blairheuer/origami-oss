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

#import <Model/DIdentifierMutableDictionary.h>

@class DEComponentUpgradeResult;
@class DEPatchContainer;
@class DEValue;

NS_ASSUME_NONNULL_BEGIN

@interface DEPatchContainerValidator : NSObject

// NOTE: This is only used when loading compositions and exporting patches. See DEInsertionModelChangeProcessor
// for validation that occurs when processing an insertion model as the result of using the Editor!

// Checks the model for any inconsistencies. Will return the same model if the model is valid, a different model
// if the model was invalid but could be fixed, and nil if the model was invalid and could not be fixed.
+ (nullable DEComponentUpgradeResult *)validateContainer:(DEPatchContainer *)container
                                            staticValues:(DIdentifierDictionary<DEValue *> *)staticValues
                                               outErrors:(NSArray<NSError *> *_Nullable *_Nullable)outErrors;

@end

NS_ASSUME_NONNULL_END
