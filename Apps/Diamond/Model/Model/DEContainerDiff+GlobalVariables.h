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

#import <Model/DEContainerDiff.h>

NS_ASSUME_NONNULL_BEGIN

@interface DEContainerDiff (GlobalVariables)

/**
 This method checks a container diff for changes that require patch modifications to sync global variables.
 Note that this method should be used only with the purpose of searching for changes that affect the state of global variables in the document.

 The following lists the changes that we are looking for:

 - Inserting, removing, or changing a global wireless receiver
 - Inserting, removing, or changing a global wireless broadcaster
 - Inserting or removing a subcomponent that has global variable proxy ports
 - Changes to any of the global variable proxy ports on a subcomponent
 */
- (BOOL)changesRequireGlobalVariableSync;

@end

NS_ASSUME_NONNULL_END
