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

@class DEDocumentController;
@class DEMCPRequestHandler;

NS_ASSUME_NONNULL_BEGIN

/**
 Runs the MCP server while the enableMCPServer setting is on, starting and stopping it when the setting changes.
 Each running Origami Studio serves its own socket, `<pid>.sock` in DEMCPBridgeSocketDirectoryPath(), so several
 builds can run at once. While serving, it points DEMCPBridgeStableHelperPath() at this app's origami-mcp helper unless
 it already points at a newer app's. Main thread only.
 */
D_FINAL_CLASS
@interface DEMCPServerController : NSObject

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithDocumentController:(DEDocumentController *)documentController NS_DESIGNATED_INITIALIZER;

/// The request handler the server answers with: every tool, for the documents of `documentController`. The Debug
/// Console's `mcp` command uses it too, so both answer exactly the same way.
+ (DEMCPRequestHandler *)newRequestHandlerWithDocumentController:(DEDocumentController *)documentController;

/// Starts following the setting, and the server if the setting is on.
- (void)start;

/// Stops the server and stops following the setting.
- (void)stop;

@end

NS_ASSUME_NONNULL_END
