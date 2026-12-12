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
#import <EditorLib/DELayerStyleModel.h>

@interface DEPasteStyleInfo : NSObject

+ (BOOL)pasteboardContainsUsableData:(NSPasteboard *)pasteboard;

/**
 Creates a DEPasteStyleInfo for writing to the pasteboard.

 @param layerStyle An object containing the style values.
 @return an instance of DEPasteStyleInfo
 */
+ (instancetype)pasteInfoWithStyle:(DELayerStyleModel *)layerStyle;

/**
 Create a DEPasteStyleInfo for reading from the pasteboard.

 @param pasteboard The pasteboard to read from
 @return an instance of DEPasteStyleInfo
 */
+ (instancetype)pasteInfoFromPasteboard:(NSPasteboard *)pasteboard;

/**
 Serializes the Style values to the pasteboard.

 @param pasteboard The pasteboard to write.
 @return YES if data was successfully written to the pasteboard, NO otherwise.
 */
- (BOOL)writeToPasteboard:(NSPasteboard *)pasteboard;

@property (nonatomic, readonly) DELayerStyleModel *styleInfo;

#pragma mark - Misc

/**
 Checks Equality between two DEPasteStyleInfo objects.

 @param other A DEPasteStyleInfo to compare
 @return YES if two Paste styles are the same
 */
- (BOOL)isEqualToPasteStyleInfo:(DEPasteStyleInfo *)other;

@end
