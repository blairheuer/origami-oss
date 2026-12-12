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
 `{ "op": "addResource", "path", "as", "parent", "index", "name" }`: brings a file on this Mac (an image, video, Lottie
 animation, keyframes, sound, 3D model, data file…) into the document, as dragging it in does.
 - Without `parent` / `index`, later operations use it as a value: `{ "resource": "$<as>" }` on an input that takes that
   kind of file. A resource nothing uses fails the call, since the document would not keep it.
 - With `parent` and `index`, it also adds the layer that shows it (Image, Video, Lottie or Keyframes layer, sized to the
   file), as dropping the file in the layer list does; `as` then also names that layer, and `name` renames it.
 The files are read before the call runs (DEEditTool resolves them), so a missing or unknown file fails it before anything
 changes.
 */
D_FINAL_CLASS
@interface DEMCPAddResourceOperation : NSObject <DEMCPEditOperation>

/// The `path` of each `addResource` in `operations`, by index: what the call reads before running.
+ (NSDictionary<NSNumber *, NSString *> *)pathsInOperations:(NSArray<id> *)operations;

@end

NS_ASSUME_NONNULL_END
