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

#import <Cocoa/Cocoa.h>
#import <DEDevice/DEDeviceInfo.h>
#import <DYDesktop/DYContainerView+Subclass.h>
#import <Model/DEPatchType.h>
#import <Utils/DDefines.h>

@class DEPatchLibrary;
@class DEPatchLibraryInfo;

// Wrapper around WKWebView because we implement a delegate method that must have its
// completion block called or it crashes and containing having the view itself handle
// this ensures that the delegate will exist to respond whenever the delegate is set.
@interface DEPatchInfoDescriptionWebView : DYContainerView

D_INIT_WITH_CODER_UNAVAILABLE
D_INIT_WITH_FRAME_UNAVAILABLE

- (instancetype)init NS_DESIGNATED_INITIALIZER;

// Whether this is for a graph or layer patch.
@property (nonatomic, readwrite, assign) DEPatchType patchType;

// Info for the current container.
@property (nonatomic, readwrite, strong) DEPatchLibraryInfo *info;

// Patch library, for looking up related patches.
@property (nonatomic, readwrite, strong) DEPatchLibrary *patchLibrary;

// If component variant images are ready to display in documentation.
@property (nonatomic, readwrite, assign) BOOL imagesReadyForDisplay;

// If component variant images are ready to display in documentation.
@property (nonatomic, readwrite, assign) BOOL pixelcloudLinksReadyForDisplay;

// If component variant images are ready to display in documentation.
@property (nonatomic, readwrite, copy) NSDictionary<NSString *, NSString *> *pixelcloudURLs;

// Current device
@property (nonatomic, readwrite, copy) DEDeviceInfo *device;

// If YES we won't show the shrug when async results are still loading
@property (nonatomic, readwrite, assign) BOOL loadingAsyncResults;

@end
