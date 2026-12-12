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

#import <DEDevice/DEDeviceInfo.h>
#import <DYDesktop/DYContainerView.h>
#import <Model/DEPatchType.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

@class DEPatchLibrary;
@class DEPatchLibraryInfo;

@interface DEPatchPickerInfoContainer : DYContainerView

D_INIT_AND_NEW_UNAVAILABLE

@property (nonatomic, assign) BOOL loadingAsyncResults;

- (void)updateWithLibraryInfo:(DEPatchLibraryInfo *)info
                       patchType:(DEPatchType)patchType
                    patchLibrary:(DEPatchLibrary *)patchLibrary
           imagesReadyForDisplay:(BOOL)imagesReadyForDisplay
  pixelcloudLinksReadyForDisplay:(BOOL)pixelcloudLinksReadyForDisplay
                  pixelcloudURLs:(NSDictionary<NSString *, NSString *> *)pixelcloudURLs
                          device:(DEDeviceInfo *)device;

- (void)clear;

@end

NS_ASSUME_NONNULL_END
