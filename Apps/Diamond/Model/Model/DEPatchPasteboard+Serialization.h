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

#import <Model/DEPatchPasteboard.h>

NS_ASSUME_NONNULL_BEGIN

@interface DEPatchPasteboard (Serialization)

/// Takes a serialized NSData and attempts to convert it into a DEPatchPasteboard.
/// If the NSData does not correspond to a valid DEPatchPasteboard it returns nil.
/// @param resourceDestination is the folder where all the resources in this pasteboard will be copied to on paste
+ (nullable DEPatchPasteboard *)patchPasteboardWithData:(nullable NSData *)data
                                    resourceDestination:(NSURL *)resourceDestination;

/// Converts a DEPatchPasteboard into a serialized NSData
- (nullable NSData *)serializedData;

/// Serializes the pasteboard into a JSON string using the Pasteboard flatbuffer schema.
- (nullable NSString *)serializedJSONString;

/// Deserializes a JSON string (conforming to the Pasteboard flatbuffer schema) into a DEPatchPasteboard.
+ (nullable DEPatchPasteboard *)patchPasteboardWithJSONString:(NSString *)jsonString
                                          resourceDestination:(NSURL *)resourceDestination;

@end
NS_ASSUME_NONNULL_END
