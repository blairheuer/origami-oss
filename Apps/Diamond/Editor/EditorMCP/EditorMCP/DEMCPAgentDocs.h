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

NS_ASSUME_NONNULL_BEGIN

/**
 The agent documentation of patches and library components (`Docs/agent/patches.json` and `components.json`), keyed by
 prototype: the source of truth for prose that the patch library does not carry (description, pseudocode, how it works,
 examples, notes, code samples, port descriptions). Structure always comes from the patch definitions, never from here.
 Read-only.
 */
D_FINAL_CLASS
@interface DEMCPAgentDocs : NSObject

D_INIT_AND_NEW_UNAVAILABLE

/// Entries keyed by prototype, each as in the JSON files.
- (instancetype)initWithEntries:(NSDictionary<NSString *, NSDictionary<NSString *, id> *> *)entries
  NS_DESIGNATED_INITIALIZER;

/// The documentation bundled with the app, empty when the files are not there (external builds, tests).
+ (instancetype)bundledDocs;

/// The entry for a prototype, or nil.
- (nullable NSDictionary<NSString *, id> *)entryForPrototype:(NSString *)prototype;

/// A text field of the entry with authoring comments (`<!-- … -->`) removed, or nil when empty.
- (nullable NSString *)textForKey:(NSString *)key prototype:(NSString *)prototype;

/// The documented port of the entry: by direction (`input` / `output`) and name, else by direction and tag.
- (nullable NSDictionary<NSString *, id> *)portWithDirection:(NSString *)direction
                                                        name:(NSString *)name
                                                         tag:(NSString *)tag
                                                   prototype:(NSString *)prototype;

@end

NS_ASSUME_NONNULL_END
