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

#import <vector>

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface NSURL (OrigamiDocument)

/// Returns the .diamond bundle for a given URL
///
/// if the file is already .diamond, just returns the same URL
/// for .origami files, it takes care of unzipping into a temporary folder and the out parameter isTemporal is set to true
/// An error is returned when something goes wrong with the unzip or the URL is not a diamond/origami file.
/// Note: This is not an idempotent method and can also be expensive when unzip is needed, avoid calling it more than once for the same url.
- (nullable NSURL *)origamiFileURL:(out BOOL *)isTemporal error:(out NSError *_Nullable *_Nullable)error;

/// Returns flatbuffers serialized representation of the graph file for a given bundle.
/// @error reports any possible error from the flatbuffers unmarshalling.
- (std::vector<uint8_t>)serializedGraphFromOrigamiURL:(out NSError *_Nullable *_Nonnull)error;

@end

NS_ASSUME_NONNULL_END
