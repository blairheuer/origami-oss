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

#include <vector>

#import <Foundation/Foundation.h>

#import <diamond/foundation/unstructured.h>

namespace diamond::engine {
/// Helper to check if the NSNumber is a boolean.
extern BOOL nsNumberIsBoolean(NSNumber *const n);

/// Returns an Objective-C object representation of the C++ Unstructured object.
extern id objectFromUnstructured(const Unstructured &unst);

/// Returns a C++ Unstructured object representation of the Objective-C object.
extern Unstructured unstructuredFromObject(id<NSObject> obj);
} // namespace diamond::engine
