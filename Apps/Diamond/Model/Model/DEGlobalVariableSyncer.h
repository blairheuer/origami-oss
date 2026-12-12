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

NS_ASSUME_NONNULL_BEGIN

@interface DEGlobalVariableSyncer : NSObject

/**
 This class is responsible for updating the given container to ensure that all connections needed for global variables are properly wired.
 The returned patch will contain all the required modifications for global variable values to pass through or within the patch.

 This handles the following cases:

   - Connecting global wireless receivers and associated global broadcasters that are in the same container.
   - Connecting exposed global variable proxy ports on subcomponents to a global wireless broadcaster.
   - Connecting exposed global variable proxy ports on subcomponents to another exposed global variable proxy port.
   - Exposing global variable proxy ports for global wireless receivers that do not have an associated global broadcaster in this container.
 */
+ (__kindof DEPatchContainer *)syncGlobalVariables:(__kindof DEPatchContainer *)patch;

/**
 This method checks to see if anything has changed in regards to the global variable proxy input ports.

 We are looking for proxy ports that have been:
 - Removed
 - Added
 - Modified

 Note that this method should only be used to set a temporary flag alerting the model controller to sync the global variables in a container.
 */
+ (BOOL)globalProxyPortsChanged:(NSArray<DEPortModel *> *)oldInputs updatedPorts:(NSArray<DEPortModel *> *)newInputs;

@end
NS_ASSUME_NONNULL_END
