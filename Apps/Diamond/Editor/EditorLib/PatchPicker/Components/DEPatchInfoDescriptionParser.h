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

#import <AppKit/AppKit.h>
#import <DEDevice/DEDeviceInfo.h>

@class DEModelController;
@class DEPatchLibrary;
@class DEPatchLibraryInfo;

@protocol DEPatchInfoDescriptionParserDelegate <NSObject>

- (void)refreshSelected;

@end

@interface DEPatchInfoDescriptionParserCache : NSObject
@end

@interface DEPatchInfoDescriptionParser : NSObject

@property (nonatomic, strong) NSMutableDictionary<NSString *, NSString *> *pixelcloudURLs;

@property (nonatomic, weak) id<DEPatchInfoDescriptionParserDelegate> delegate;

- (void)setDelegate:(id<DEPatchInfoDescriptionParserDelegate>)delegate;

- (BOOL)generatedImagePathExists:(NSURL *)url;
- (NSURL *)imagePathForPatchInfo:(DEPatchLibraryInfo *)patchInfo
                        andProps:(NSDictionary<NSString *, id> *)componentProps
                       andDevice:(DEDeviceInfo *)device;

// Description Parsing
- (BOOL)renderComponentVariants:(DEPatchLibraryInfo *)patchInfo
                   patchLibrary:(DEPatchLibrary *)patchLibrary
                modelController:(DEModelController *)modelController
                         device:(DEDeviceInfo *)device;
- (BOOL)renderPixelcloudPosts:(DEPatchLibraryInfo *)patchInfo;

// HTML Parsing
- (NSString *)findAndReplaceVariantScripts:(NSString *)descriptionHTML
                                 patchInfo:(DEPatchLibraryInfo *)patchInfo
                                deviceInfo:(DEDeviceInfo *)device;
- (NSString *)findAndReplacePixelcloudLinks:(NSString *)descriptionHTML;
- (NSString *)findAndReplaceInternalDocumentationLinks:(NSString *)descriptionHTML;
@end
