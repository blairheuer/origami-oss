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

NS_ASSUME_NONNULL_BEGIN

/**
 Protocol to route output in an organized way to the results console
 */
@protocol DDebugConsoleOutput <NSObject>

@property (nonnull, nonatomic, copy) NSParagraphStyle *paragraphStyle;

- (void)clearScreen;
- (void)setFont:(NSFont *)font;

// Adjust indent put in front of all lines
- (void)increaseIndent;
- (void)decreaseIndent;
- (void)resetIndent;

// Writing lines
- (void)write:(NSString *)string;
- (void)writeLine:(NSString *)string;
- (void)write:(NSString *)string withColor:(NSColor *)color;
- (void)writeLine:(NSString *)string withColor:(NSColor *)color;

// Reading input
// Flags the console as ready for input
- (void)readyForInput;
// If there is currently text able to be entered into the console this will return
// the current buffer
- (nullable NSString *)currentInputBuffer;

// Writing empty lines
- (void)writeNewLine;

// Helpers for common cases
- (void)writeInfoSameLine:(NSString *)format, ... NS_FORMAT_FUNCTION(1, 2);
- (void)writeInfo:(NSString *)format, ... NS_FORMAT_FUNCTION(1, 2);
- (void)writeError:(NSString *)format, ... NS_FORMAT_FUNCTION(1, 2);
- (void)writeWarning:(NSString *)format, ... NS_FORMAT_FUNCTION(1, 2);
- (void)writeSuccess:(NSString *)format, ... NS_FORMAT_FUNCTION(1, 2);
- (void)writeCommand:(NSString *)format, ... NS_FORMAT_FUNCTION(1, 2);

@end

NS_ASSUME_NONNULL_END
