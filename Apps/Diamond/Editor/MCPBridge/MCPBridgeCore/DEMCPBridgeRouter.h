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

/**
 Presents every running Origami Studio to one MCP client as a single server:

 - `initialize` returns the newest instance's answer, or a fallback when none is running.
 - `list_documents` asks every instance and merges their documents.
 - Any other tool call goes to the instance that owns its `document` argument.
 - Everything else goes to the newest instance.

 Instances are connected and initialized as they are found, with the client's `initialize` parameters.
 */
D_FINAL_CLASS
@interface DEMCPBridgeRouter : NSObject

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithInstanceProvider:(id<DEMCPBridgeInstanceProvider>)instanceProvider NS_DESIGNATED_INITIALIZER;

/// Handles one client message (a single line, without its newline). Returns the response line, or nil for a notification.
- (nullable NSData *)responseForMessage:(NSData *)message;

@end

NS_ASSUME_NONNULL_END
