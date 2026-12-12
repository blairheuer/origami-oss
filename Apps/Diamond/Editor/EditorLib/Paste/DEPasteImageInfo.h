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
#import <EditorLib/DEPasteType.h>

@class DEProspectiveResource;

@interface DEPasteImageInfo : NSObject

+ (instancetype)pasteInfoFromPasteboard:(NSPasteboard *)pasteboard;

+ (BOOL)pasteboardContainsUsableData:(NSPasteboard *)pasteboard;

// Returns all bitmap and vector content types, ordered based on preference.
@property (class, nonatomic, readonly, copy) NSArray *validContentTypes;

// The preferred type based on the pasteboard data and bitmap/vector preference.
@property (nonatomic, readonly, assign) DEPasteType preferredPasteType;

// The content type for the given format, if any.
@property (nonatomic, readonly, copy) NSString *vectorContentType;
@property (nonatomic, readonly, copy) NSString *bitmapContentType;

- (DEProspectiveResource *)bitmapImageWithOriginScale:(CGFloat)originScale;
- (DEProspectiveResource *)vectorImageWithOriginScale:(CGFloat)originScale;

@property (nonatomic, readonly, assign) BOOL hasBitmapData;
@property (nonatomic, readonly, assign) BOOL hasVectorData;

#pragma mark - Misc

- (BOOL)isEqualToPasteImageInfo:(DEPasteImageInfo *)other;

@end
