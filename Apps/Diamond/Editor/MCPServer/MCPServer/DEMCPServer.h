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

@class DEMCPRequestHandler;

NS_ASSUME_NONNULL_BEGIN

/**
 Serves MCP clients over a Unix domain socket: newline-delimited JSON-RPC messages in both directions, one client per
 connection. Only processes of the same user can connect (the socket file is 0600 and peers are checked). Every message
 is answered by the request handler on the main thread.
 */
D_FINAL_CLASS
@interface DEMCPServer : NSObject

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithSocketPath:(NSString *)socketPath
                    requestHandler:(DEMCPRequestHandler *)requestHandler NS_DESIGNATED_INITIALIZER;

@property (nonatomic, readonly, copy) NSString *socketPath;

/// Creates the socket, replacing any file at its path, and starts accepting clients. Main thread only.
- (BOOL)startWithError:(NSError **)error;

/// Removes the socket file, stops accepting clients and disconnects the connected ones. Main thread only.
- (void)stop;

@end

NS_ASSUME_NONNULL_END
