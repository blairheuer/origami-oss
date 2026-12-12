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

#import <diamond/foundation/path.h>
#import <diamond/foundation/types.h>

NS_ASSUME_NONNULL_BEGIN

/// The read-format JSON of engine values that tools also find outside ports (render_tree).

/// A solid color as RGBA (`{ R, G, B, A }`, 0-1); a gradient as `{ "gradient": … }`.
NSDictionary<NSString *, id> *DEMCPGradientColorJSON(const diamond::engine::GradientColor &gradient);

/// A path as its elements: `{ type, point }`, curves with `curveFrom` / `curveTo`.
NSArray<NSDictionary<NSString *, id> *> *DEMCPPathJSON(const diamond::engine::Path &path);

NS_ASSUME_NONNULL_END
