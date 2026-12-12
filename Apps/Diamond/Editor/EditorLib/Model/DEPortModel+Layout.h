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

#import <Model/DEPortModel.h>

@interface DEPortModel (Layout)

- (BOOL)isVisibleWithLayoutSystem:(BOOL)inLayoutSystem
           onRootLayerInComponent:(BOOL)onRootLayerInComponent
             absolutelyPositioned:(BOOL)absolutelyPositioned
                            bound:(BOOL)bound;

/// Right now this is special cased to the Position port.
/// X and Y aren't editable if it is within layout and is relatively positioned.
- (BOOL)isEditableWithLayoutSystem:(BOOL)inLayoutSystem absolutelyPositioned:(BOOL)absolutelyPositioned;
@end
