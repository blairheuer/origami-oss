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

/**
 `{ "op": "set", "id": …, "inputs": { "<input>": <write>, … } }`: writes inputs as read shows them
 (`Docs/plans/OrigamiMCPWriteFormat.md`). A write is a value (which disconnects the input), `{ "from": "<id>.<output>" }` (a
 connection, replacing the input's), or `null` (disconnect and go back to the default). A layer's input is connected
 through a binding, created or reused as the patch editor does, and on a multi-component layer input each component can
 be a value or a connection: `{ "X": 120, "Y": { "from": … } }`. A connection from a layer's output goes through a new
 output binding. Inputs driven by a Virtual Sublayer cannot be written.
 */
D_FINAL_CLASS
@interface DEMCPSetOperation : NSObject <DEMCPEditOperation>
@end

NS_ASSUME_NONNULL_END
