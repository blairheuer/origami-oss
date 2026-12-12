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

#import <ComponentInfoLib/DEPatchInfoContentController.h>
#import <DYDesktop/DYViewController.h>
#import <Model/DEPatchType.h>
#import <Utils/DDefines.h>

@class DEPatchLibrary;
@class DEPatchLibraryInfo;

NS_ASSUME_NONNULL_BEGIN

/**
 View controller that shows the documentation for a given patch as well as a link to view the entire documentation
 */
@interface DEComponentPopoverViewDocumentationViewController : DYViewController <DEPatchInfoContentController>
D_INIT_AND_NEW_UNAVAILABLE
D_INIT_WITH_CODER_UNAVAILABLE
D_INIT_WITH_NIB_NAME_UNAVAILABLE

- (instancetype)initWithLibraryInfo:(DEPatchLibraryInfo *)info
                          patchType:(DEPatchType)patchType
                       patchLibrary:(DEPatchLibrary *)patchLibrary
              imagesReadyForDisplay:(BOOL)imagesReadyForDisplay
     pixelcloudLinksReadyForDisplay:(BOOL)pixelcloudLinksReadyForDisplay
                     pixelcloudURLs:(NSDictionary<NSString *, NSString *> *)pixelcloudURLs NS_DESIGNATED_INITIALIZER;

@end

NS_ASSUME_NONNULL_END
