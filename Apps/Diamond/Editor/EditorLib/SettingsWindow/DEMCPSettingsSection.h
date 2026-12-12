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

@class DYNode;

NS_ASSUME_NONNULL_BEGIN

/**
 The MCP section of the AI settings: the switch for the MCP server (the enableMCPServer setting) and, for each agent
 that can use it, what to run or add to connect it.
 */
D_FINAL_CLASS
@interface DEMCPSettingsSection : NSObject

/// The section's layout node; the section keeps it and its controls alive.
@property (nonatomic, readonly, strong) DYNode *node;

/// Shows the setting's current value.
- (void)reload;

@end

NS_ASSUME_NONNULL_END
