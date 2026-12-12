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

#import <EditorModel/DEInsertionModel.h>
#import <EditorModel/DEModel.h>

NS_ASSUME_NONNULL_BEGIN

@interface DEBuiltinInstance (TestUtils)
+ (instancetype)_fakeInstance:(DEIdentifier)identifier
                   withInputs:(NSArray<NSNumber *> *)inputs
                   andOutputs:(NSArray<NSNumber *> *)outputs;
@end

@interface DEComponent (TestUtils)
+ (instancetype)_fakeComponent:(DEIdentifier)identifier
                    withInputs:(NSArray<NSNumber *> *)inputs
                    andOutputs:(NSArray<NSNumber *> *)outputs;
@end

@interface DERoot (TestUtils)

/* This helper allow you to easily build a composition with connections to quickly model the before and after
 * states of a mutation.
 *
 * = subpatchConfigs =
 *
 *   You define a root or patches within a patch by a dictionary for the subpatchConfigs, this consists of:
 *
 *     - "conns"     - Maps to a dictionary of connections within this patch mapping input port identifiers
 *                     to the output port on the other side of the desired connection.
 *                     e.g.: @"conns" : @{ @1001 : @2101 }
 *     - identifiers - Maps to a "patchConfig" dictionary to define a patch within this patch, see below.
 *                     e.g.: @1001 : @{ ... }
 *
 *
 * = patchConfigs =
 *
 *   You define patch by a dictionary that consists of the following:
 *
 *     - "inputs"     - Maps to an array of identifiers for the input ports.
 *                      e.g.: @"inputs" : @[ @1001 ]
 *     - "outputs"    - Maps to an array of identifiers for the output ports.
 *                      e.g.: @"outputs" : @[ @1101 ]
 *     - "subpatches" - Maps to a "subpatchConfig" dictionary for descripting patches/connections within
 *                      this patch; see above.
 *                      e.g.: @"subpatches" : @{ ... }
 *
 *
 */
+ (instancetype)_fakeRoot:(NSDictionary *)subpatchConfigs;
@end

NS_ASSUME_NONNULL_END
