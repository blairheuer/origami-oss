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

#import <EditorLib/DESemaphoreSource.h>

@class DEDeviceInfo;
@class DEInsertionModel;
@class DEPatchLibrary;
@class DEProspectiveResource;

NS_ASSUME_NONNULL_BEGIN

extern NSString *const kDESemaphoreReaderErrorDomain;

typedef void (^DESemaphoreReaderCallback)(DEInsertionModel *_Nullable insertionModel,
                                          NSArray<DEProspectiveResource *> *_Nullable prospectiveResources,
                                          NSArray<NSError *> *_Nullable warnings,
                                          NSError *_Nullable error);

@interface DESemaphoreReader : NSObject

/**
 * @abstract Processes semaphore commands and calls callback with results.
 * @param semaphore Array of semaphore commands to process.
 * @param patchLibrary The patch library containing layers to use for insertion.
 * @param anchorCenterRootLayers Whether to anchor center root layers, useful if inserting unpositioned item.
 * @param insertionPosition The position to insert the root layers
 * @param useInsertionPosition Whether to use the insertionPosition
 * @param useScreensForArtboards - when YES this will create screen layers and states. When NO, artboards will just be groups
 * @param source Where the semaphore comes from, such as figma, sketch, or origami
 * @param callback Block to call with result of processing semaphore.
 * @returns void
 */
+ (void)processSemaphore:(nullable NSArray<id> *)semaphore
            patchLibrary:(DEPatchLibrary *)patchLibrary
                  device:(nullable DEDeviceInfo *)device
  anchorCenterRootLayers:(BOOL)shouldCenterRootLayers
       insertionPosition:(CGPoint)insertionPosition
    useInsertionPosition:(BOOL)useInsertionPosition
  useScreensForArtboards:(BOOL)useScreensForArtboards
      originForArtboards:(CGPoint)originForArtboards
                  source:(DESemaphoreSource)source
                callback:(DESemaphoreReaderCallback)callback;

@end

NS_ASSUME_NONNULL_END
