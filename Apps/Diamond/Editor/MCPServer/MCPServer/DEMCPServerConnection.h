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

#import <Utils/DDefines.h>

@class DEMCPServerConnection;

NS_ASSUME_NONNULL_BEGIN

@protocol DEMCPServerConnectionDelegate <NSObject>
/// One message from the client, without its newline. Main thread.
- (void)connection:(DEMCPServerConnection *)connection didReceiveLine:(NSData *)line;
/// The client went away. Main thread.
- (void)connectionDidClose:(DEMCPServerConnection *)connection;
@end

/// One client connected to the MCP server socket: splits what it sends into lines and writes responses back. Main thread.
D_FINAL_CLASS
@interface DEMCPServerConnection : NSObject

D_INIT_AND_NEW_UNAVAILABLE

/// Takes ownership of the file descriptor and closes it when the connection closes.
- (instancetype)initWithFileDescriptor:(int)fileDescriptor
                              delegate:(id<DEMCPServerConnectionDelegate>)delegate NS_DESIGNATED_INITIALIZER;

- (void)startReading;
- (void)sendLine:(NSData *)line;
- (void)close;

@end

NS_ASSUME_NONNULL_END
