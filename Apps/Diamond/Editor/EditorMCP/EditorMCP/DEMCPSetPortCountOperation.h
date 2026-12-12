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

#import <EditorMCP/DEMCPEditOperation.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

/// `{ "op": "setPortCount", "id", "inputs": n }` (or `"outputs"`): the patch's + and − buttons, setting how many of its
/// repeating ports it has, within describe's `inputCount` / `outputCount`. Connections to ports that go away are removed.
D_FINAL_CLASS
@interface DEMCPSetPortCountOperation : NSObject <DEMCPEditOperation>
@end

NS_ASSUME_NONNULL_END
