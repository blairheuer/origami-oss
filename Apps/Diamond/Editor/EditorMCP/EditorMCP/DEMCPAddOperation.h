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

/// `{ "op": "add", "prototype": …, "as": …, "name": …, "source": … }`: adds a patch or a layer from the patch library (a
/// prototype describe lists). A layer also needs its place, `parent` (null for the top level) and `index` (0 is the
/// frontmost child). A JavaScript patch starts with `source`, or Origami's starting script. The patch editor lays new
/// patches out when it shows the container. Document components come later.
D_FINAL_CLASS
@interface DEMCPAddOperation : NSObject <DEMCPEditOperation>
@end

NS_ASSUME_NONNULL_END
