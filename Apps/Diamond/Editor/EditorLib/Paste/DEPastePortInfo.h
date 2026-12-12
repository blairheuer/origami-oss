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
#import <Model/DEPortModel.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

D_FINAL_CLASS
@interface DEPastePortInfo : NSObject

D_INIT_AND_NEW_UNAVAILABLE

+ (BOOL)pasteboardContainsUsableData:(NSPasteboard *)pasteboard;

/**
 Creates a DEPastePortInfo for writing to the pasteboard.

 @param inputs an array of input ports to be copied.
 @param outputs and array of output ports to be copied.
 @return an instance of DEPastePortInfo
 */
+ (nullable instancetype)pasteInfoWithInputPorts:(NSArray<DEPortModel *> *)inputs
                                      outputPort:(NSArray<DEPortModel *> *)outputs;

/**
 Create a DEPastePortInfo for reading from the pasteboard.

 @param pasteboard The pasteboard to read from
 @return an instance of DEPastePortInfo
 */
+ (nullable instancetype)pasteInfoFromPasteboard:(NSPasteboard *)pasteboard;

/**
 Serializes the array of Ports to the pasteboard.

 @param pasteboard The pasteboard to write.
 @return YES if data was successfully written to the pasteboard, NO otherwise.
 */
- (BOOL)writeToPasteboard:(NSPasteboard *)pasteboard;

@property (nonatomic, readonly) NSArray<DEPortModel *> *inputPorts;
@property (nonatomic, readonly) NSArray<DEPortModel *> *outputPorts;

@end

NS_ASSUME_NONNULL_END
