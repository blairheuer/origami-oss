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

#import <EditorLib/DEPasteImageInfo.h>
#import <EditorLib/DEPasteJavaScriptPatchInfo.h>
#import <EditorLib/DEPastePatchInfo.h>
#import <EditorLib/DEPasteSemaphoreInfo.h>
#import <EditorLib/DEPasteStyleInfo.h>
#import <EditorLib/DEPasteTextInfo.h>
#import <EditorLib/DEPasteType.h>
#import <Model/DEResourceType.h>

@class DEEditorFocus;

@interface DEPasteInfo : NSObject

+ (instancetype)pasteInfoFromPasteboard:(NSPasteboard *)pasteboard
                              withFocus:(DEEditorFocus *)focus
                    resourceDestination:(NSURL *)resourceDestination;

+ (instancetype)pasteInfoFromSemaphoreString:(NSString *)semaphoreString withFocus:(DEEditorFocus *)focus;

+ (BOOL)pasteboardContainsUsableData:(NSPasteboard *)pasteboard;

+ (BOOL)pasteboardContainsPatchData:(NSPasteboard *)pasteboard;
+ (BOOL)pasteboardContainsImageData:(NSPasteboard *)pasteboard;
+ (BOOL)pasteboardContainsSemaphoreData:(NSPasteboard *)pasteboard;
+ (BOOL)pasteboardContainsLayerStyleData:(NSPasteboard *)pasteboard;
+ (BOOL)pasteboardContainsTextData:(NSPasteboard *)pasteboard;
+ (BOOL)pasteboardContainsJavaScriptPatchData:(NSPasteboard *)pasteboard;

@property (nonatomic, readonly, strong) DEPasteImageInfo *image;
@property (nonatomic, readonly, strong) DEPastePatchInfo *patch;
@property (nonatomic, readonly, strong) DEPasteSemaphoreInfo *semaphore;
@property (nonatomic, readonly, strong) DEPasteStyleInfo *layerStyle;
@property (nullable, nonatomic, readonly, strong) DEPasteTextInfo *textInfo;

/// Set when the pasteboard's plain text structurally resembles Origami JS patch
/// ("Patch Builder") source. When present, paste dispatchers should build a JS
/// patch from `jsPatch.script` instead of a text Splitter.
@property (nullable, nonatomic, readonly, strong) DEPasteJavaScriptPatchInfo *jsPatch;

/// Plain-text content from the pasteboard, but only when no richer payload
/// (patch/image/semaphore/layer style/JSON/JS patch) claimed the pasteboard.
/// Use this in paste dispatchers that want to treat plain text as a fallback.
@property (nullable, nonatomic, readonly, copy) NSString *text;

#pragma mark - Pasted Info

@property (nonatomic, readonly, assign) DEPasteType pastedType;
@property (nonatomic, readonly, assign) CGFloat pastedOriginScale;
@property (nonatomic, readonly, assign) CGPoint pastedPosition;
@property (nonatomic, readonly, assign) BOOL pastedUsePosition;
@property (nonatomic, readonly, strong) DEEditorFocus *focus;

#pragma mark - Mutations

- (instancetype)pasteInfoWithSemaphore:(DEPasteSemaphoreInfo *)semaphore;

- (instancetype)pasteInfoWithPastedType:(DEPasteType)pasteType
                            originScale:(CGFloat)originScale
                               position:(CGPoint)position
                            usePosition:(BOOL)usePosition;

#pragma mark - Helpers

/// Returns the valid file extensions that can be pasted into a media preview of the given type.
+ (NSArray<NSString *> *)validFileExtensionsForMediaPreviewOfType:(DEResourceType)type;

#pragma mark - Misc

- (BOOL)isEqualToPasteInfo:(DEPasteInfo *)other;

@end
