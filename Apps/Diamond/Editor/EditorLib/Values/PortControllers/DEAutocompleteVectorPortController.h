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

#import <EditorLib/DEAutocompletePortController.h>

/**
 This protocol also conforms to the single axis version because that's needed anyway.
 */
@protocol DEAutocompleteVectorPortController <DEAutocompletePortController>

/**
 This should return how many components/subports this vector type has

 @param typeInfo This is the current type info from the port.
 @return The number of components this vector type has (e.g. 2 for DEFloatVec2)
 */
- (NSUInteger)numberOfComponentsForTypeInfo:(DETypeInfo *)typeInfo;

/**
 This should return an array of labels that will be shown on each component of the vector.
 Usually this method can utilize [DEValueFormatter labelTextsForFloatType:TYPE] but can also return custom labels.

 @param typeInfo This is the current type info from the port.
 @return An array of labels. The count of the array MUST be the same as the value returned from -numberOfComponents.
 */
- (NSArray<NSString *> *)subportLabelsForTypeInfo:(DETypeInfo *)typeInfo;
@end
