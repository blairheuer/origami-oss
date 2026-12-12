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

#import <MCPServer/DEMCPTool.h>
#import <Utils/DDefines.h>

@class DEDocumentController;
@class DEModelController;

NS_ASSUME_NONNULL_BEGIN

/// `read_source`: a JavaScript patch's script or a Shader layer's SKSL, which read never shows, so an agent can read it before
/// changing it with edit's `setSource`. For a script, `sharedWith` lists the other patches using the same script file.
D_FINAL_CLASS
@interface DEMCPReadSourceTool : NSObject <DEMCPTool>

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithDocumentController:(DEDocumentController *)documentController NS_DESIGNATED_INITIALIZER;

/// The tool's result without `document`, or `{ error }`. Main thread only.
+ (NSDictionary<NSString *, id> *)sourceWithArguments:(NSDictionary<NSString *, id> *)arguments
                                      modelController:(DEModelController *)modelController;

@end

NS_ASSUME_NONNULL_END
