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

#import <Model/DComponentReference.h>

// NOTE: This file contains utilities to help with the conversion between using prototypes to identify
// component to using component references. Some of these may be temporary while cutting over and some
// maybe necessary for a long, long time for compatibility.

NS_ASSUME_NONNULL_BEGIN

#pragma mark - Mapping

/// A dictionary containing a mapping between prototypes.
typedef NSDictionary<NSString *, NSString *> DPrototypeReplacementDictionary;
/// A mutable dictionary containing a mapping between prototypes.
typedef NSMutableDictionary<NSString *, NSString *> DPrototypeReplacementMutableDictionary;
/// A dictionary containing a mapping between component references.
typedef NSDictionary<DComponentReference *, DComponentReference *> DComponentReferenceReplacementDictionary;
/// A mutable dictionary containing a mapping between component references.
typedef NSMutableDictionary<DComponentReference *, DComponentReference *>
  DComponentReferenceReplacementMutableDictionary;

NS_ASSUME_NONNULL_END
