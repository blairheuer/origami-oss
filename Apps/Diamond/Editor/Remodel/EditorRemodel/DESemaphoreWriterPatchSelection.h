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

typedef void (^DESemaphoreWriterPatchSelectionPatchInstanceMatchHandler)(DEPatchInstance *patchInstance);
typedef void (^DESemaphoreWriterPatchSelectionPatchContainerMatchHandler)(DEPatchContainer *patchContainer);

D_FINAL_CLASS
@interface DESemaphoreWriterPatchSelection : NSObject <NSCopying>

+ (instancetype)patchContainerWithPatchContainer:(DEPatchContainer *)patchContainer
  NS_SWIFT_NAME(patchContainer(patchContainer:));
+ (instancetype)patchInstanceWithPatchInstance:(DEPatchInstance *)patchInstance
  NS_SWIFT_NAME(patchInstance(patchInstance:));

D_INIT_AND_NEW_UNAVAILABLE

- (void)matchPatchInstance:
          (nullable NS_NOESCAPE DESemaphoreWriterPatchSelectionPatchInstanceMatchHandler)patchInstanceMatchHandler
            patchContainer:
              (nullable NS_NOESCAPE DESemaphoreWriterPatchSelectionPatchContainerMatchHandler)patchContainerMatchHandler
  NS_SWIFT_NAME(match(patchInstance:patchContainer:));

@end

NS_ASSUME_NONNULL_END
