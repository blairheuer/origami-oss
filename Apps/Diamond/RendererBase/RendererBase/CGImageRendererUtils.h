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

#pragma once

#import <Utils/CGImageHelpers.h>
#import <diamond/foundation/resource_file.h>
#import <diamond/foundation/resource_generated.h>
#import <diamond/foundation/types.h>

NS_ASSUME_NONNULL_BEGIN

namespace diamond::renderer {
CF_RETURNS_RETAINED
CG_EXTERN
CGImageRef __nullable CGImageCreateWithResourceData(const diamond::engine::ImageResourceData &imageResource,
                                                    NSURL *fileURL);
} // namespace diamond::renderer

NS_ASSUME_NONNULL_END
