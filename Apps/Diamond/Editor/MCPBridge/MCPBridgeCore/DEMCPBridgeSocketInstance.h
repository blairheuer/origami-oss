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

#import <MCPBridgeCore/DEMCPBridgeInstance.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

/// One connection to one running Origami Studio's socket. Requests wait for their answer, up to a timeout.
D_FINAL_CLASS
@interface DEMCPBridgeSocketInstance : NSObject <DEMCPBridgeInstance>

D_INIT_AND_NEW_UNAVAILABLE

/// Connects to the socket at the path, or returns nil when nothing is listening there.
+ (nullable instancetype)instanceConnectedToPath:(NSString *)path;

/// Takes ownership of the connected socket and closes it on `close` or when released.
- (instancetype)initWithFileDescriptor:(int)fileDescriptor path:(NSString *)path NS_DESIGNATED_INITIALIZER;

@property (nonatomic, readonly, copy) NSString *path;

- (void)close;

@end

NS_ASSUME_NONNULL_END
