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
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

typedef void (^DEInspectorSelectionInstancesMatchHandler)(NSArray<DEPatchInstance *> *layers);
typedef void (^DEInspectorSelectionContainerMatchHandler)(DEPatchContainer *component);

D_FINAL_CLASS
@interface DEInspectorSelection : NSObject <NSCopying>

+ (instancetype)containerWithComponent:(DEPatchContainer *)component NS_SWIFT_NAME(container(component:));
+ (instancetype)instancesWithLayers:(NSArray<DEPatchInstance *> *)layers NS_SWIFT_NAME(instances(layers:));

D_INIT_AND_NEW_UNAVAILABLE

- (void)matchInstances:(nullable NS_NOESCAPE DEInspectorSelectionInstancesMatchHandler)instancesMatchHandler
             container:(nullable NS_NOESCAPE DEInspectorSelectionContainerMatchHandler)containerMatchHandler
  NS_SWIFT_NAME(match(instances:container:));

@end

NS_ASSUME_NONNULL_END
