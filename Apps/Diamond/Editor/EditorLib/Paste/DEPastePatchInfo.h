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
#import <Model/DIdentifierMutableDictionary.h>

NS_ASSUME_NONNULL_BEGIN

@class DEPatchPasteboard;

extern NSString *const kDEPastePatchInfoPasteboardType;

/**
 This object represents data on the pasteboard - it can be serialized to JSON and is the model wrapper around NSPasteboard for copying patches
 */
@interface DEPastePatchInfo : NSObject

/**
 Check if the pasteboard contains appropriate data to rebuild this model

 @param pasteboard The pasteboard to check, usually NSPasteboard.generalPasteboard
 @return YES or NO depending on if the pasteboard contains the data to recreate this model
 */
+ (BOOL)pasteboardContainsUsableData:(NSPasteboard *)pasteboard;

/**
 Creates a new paste info model. This should be used when you want to write to the pasteboard

 @param patchPasteboard The normalized information to paste.
 @return A new instance of DEPastePatchInfo, ready to be written to the pasteboard
 */
+ (instancetype)pasteInfoWithPatchPasteboard:(nullable DEPatchPasteboard *)patchPasteboard;

/**
 This should be used to create an appropriate instance of DEPastePatchInfo from the pasteboard. Before calling this
 you should call +pasteboardContainsUsableData: to validate that a model can be created

 @param pasteboard The pasteboard to deserialize from
 @param resourceDestination the final directory where the copied resources will be pasted.
 @return An instance of DEPastePatchInfo with the data from the pasteboard
 */
+ (instancetype)pasteInfoFromPasteboard:(NSPasteboard *)pasteboard resourceDestination:(NSURL *)resourceDestination;

/**
 Serializes the patch model, port models, and any other data associated with the patch model to 'pasteboard'.

 @param pasteboard The pasteboard to serialize to
 @return YES if data was successfully written to the pasteboard, no if failed.
 */
- (BOOL)writeToPasteboard:(NSPasteboard *)pasteboard;

#pragma mark - Properties

@property (nullable, nonatomic, readonly) DEPatchPasteboard *patchPasteboard;

#pragma mark - Misc

- (BOOL)isEqualToPastePatchInfo:(DEPastePatchInfo *)other;

@end

NS_ASSUME_NONNULL_END
