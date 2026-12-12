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

/**
 How a container's read changed, in the read's own vocabulary (`Docs/plans/OrigamiMCPReadFormat.md`, Delta updates). Both
 reads come from DEMCPReadContainer with the same ids, so entries compare by `id`.

 - `patches`, `layers`, `comments`: `added` (full entries), `removed` (ids), `changed` (`id` plus only the fields that
   changed; an input that went back to its default is `null`). Layers compare without their nesting: when the order or
   nesting changed, `layers.hierarchy` is the full outline (ids, `children`, `masked`), front to back.
 - `interface` (components): the fields that changed; `inputs` and `outputs` are re-sent whole.

 Empty when nothing the read shows changed.
 */
FOUNDATION_EXPORT NSDictionary<NSString *, id> *DEMCPReadDelta(NSDictionary<NSString *, id> *before,
                                                               NSDictionary<NSString *, id> *after);

NS_ASSUME_NONNULL_END
