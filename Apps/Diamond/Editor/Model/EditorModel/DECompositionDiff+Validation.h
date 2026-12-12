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

#import <Model/DECompositionDiff.h>

@class DEInsertionModelChangeProcessors;

@interface DECompositionDiff (Validation)

/// Returns whether the change to the composition is valid.
- (BOOL)validateWithChangeProcessors:(DEInsertionModelChangeProcessors *)changeProcessors error:(NSError **)error;

/// Returns whether the change to the composition is valid with regards to component references.
/// This is done separately because we do not error out on it currently.
- (BOOL)validateComponentReferencesWithError:(NSError **)error;

@end
