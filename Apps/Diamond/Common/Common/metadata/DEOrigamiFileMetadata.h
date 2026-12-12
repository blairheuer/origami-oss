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

#import <optional>

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

FOUNDATION_EXPORT NSErrorDomain const DEMetadataOrigamiDomain;

enum {
  DEMetadataUnverifiedError = 1000,
  DEMetadataNotOrigamiFileError,
};

namespace diamond::metadata {
struct FileMetadata {
  NSString *identifier = @"N.A.";
  int32_t fileVersion;
  int32_t compatibilityVersion;
  NSString *createdWithAppVersion = @"N.A.";
  NSString *lastUpdatedWithAppVersion = @"N.A.";
};

std::optional<metadata::FileMetadata> getFileMetadataFromFileURL(NSURL *url, NSError *_Nullable *_Nonnull error);
} // namespace diamond::metadata

NS_ASSUME_NONNULL_END
