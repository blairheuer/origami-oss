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

NS_ASSUME_NONNULL_BEGIN

/// One running Origami Studio, reached through one connection.
@protocol DEMCPBridgeInstance <NSObject>

/// Sends a JSON-RPC request (one line, without its newline) and waits for the response with the same id. Returns nil
/// when the app went away or did not answer in time.
- (nullable NSData *)responseForRequest:(NSData *)request;

/// Sends a JSON-RPC notification, which has no response. Returns NO when the app went away.
- (BOOL)sendNotification:(NSData *)notification;

@end

/// Finds the running Origami Studio instances.
@protocol DEMCPBridgeInstanceProvider <NSObject>

/// The instances running now, most recently launched first. An instance keeps its object for as long as its connection
/// lasts, so a new object means a new connection.
- (NSArray<id<DEMCPBridgeInstance>> *)currentInstances;

/// Forgets an instance whose connection failed.
- (void)invalidateInstance:(id<DEMCPBridgeInstance>)instance;

@end

NS_ASSUME_NONNULL_END
