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

#import "DEOrigamiFileMetadata.h"

#import <string>

#import <Common/NSURL+OrigamiDocument.h>
#import <EngineTypeAdapter/objc_interop.h>
#import <Log/DLog.h>
#import <Utils/NSFileWrapper+PathDictionary.h>

#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wswitch-default"

#import <diamond/common/FlatbufferDecoder.h>
#import <diamond/foundation/flatbuffers_verifier.h>
#import <diamond/foundation/graph_generated.h>

#pragma clang diagnostic pop

NS_ASSUME_NONNULL_BEGIN

NSErrorDomain const DEMetadataOrigamiDomain = @"com.facebook.origami.metadata";

namespace diamond::metadata {
static metadata::FileMetadata _getMetadataFromFromFileURL(NSURL *_Nullable url, NSError *_Nullable *_Nonnull error)
{
  metadata::FileMetadata info;

  NSFileWrapper *fileWrapper = [[NSFileWrapper alloc] initWithURL:url
                                                          options:NSFileWrapperReadingImmediate
                                                            error:error];
  if (*error) {
    return info;
  }

  NSDictionary *serialized = [fileWrapper recursiveTransformToSerializedWithBaseURL:url];
  std::vector<uint8_t> serializedGraph;
  for (NSString *filename in serialized) {
    if ([filename isEqualToString:@"graph"]) {
      NSData *fileContents = serialized[filename];
      const uint8_t *dataBytes = (const uint8_t *)fileContents.bytes;
      // Check if it's valid flatbuffer data
      auto verifier = dflatbuffers::OrigamiVerifier(dataBytes, fileContents.length);
      if (!engine::VerifyOrigamiFileBuffer(verifier)) {
        *error = [NSError errorWithDomain:DEMetadataOrigamiDomain
                                     code:DEMetadataNotOrigamiFileError
                                 userInfo:@ {NSLocalizedDescriptionKey : @"Invalid origami file"}];

        // The buffer is not valid. Probably the data is corrupted
        return info;
      }
      // Check that it has a file identifier and thus is new enough for us to read.
      if (!diamond::engine::OrigamiFileBufferHasIdentifier(dataBytes)) {
        *error = [NSError errorWithDomain:DEMetadataOrigamiDomain
                                     code:DEMetadataNotOrigamiFileError
                                 userInfo:@ {NSLocalizedDescriptionKey : @"Not an origami file"}];
        return info;
      }
      // Do not parse the whole file, we're just interested in the metadata:

      // Get the reference to the root position.
      uint32_t ref = diamond::flatbufferDecoder::getRootObjectPosition(dataBytes);

      // File identifier is the field #5 in the table
      info.identifier = diamond::toNSString(diamond::flatbufferDecoder::getString(dataBytes, ref, 5, "N.A."));
      // Metadata is the field #10 in the table
      uint32_t metadataOffset = diamond::flatbufferDecoder::getOffsetForField(dataBytes, ref, 10);
      if (metadataOffset) {
        auto metadata = dflatbuffers::GetRoot<diamond::engine::MetadataFileF>(dataBytes + metadataOffset);

        if (metadata != NULL) {
          info.createdWithAppVersion =
            metadata->createdWith() ? diamond::toNSString(metadata->createdWith()->str()) : @"N.A.";
          info.lastUpdatedWithAppVersion =
            metadata->lastUpdatedWith() ? diamond::toNSString(metadata->lastUpdatedWith()->str()) : @"N.A.";
        }
      } else {
        info.createdWithAppVersion = @"N.A.";
        info.lastUpdatedWithAppVersion = @"N.A.";
      }
      info.compatibilityVersion = diamond::flatbufferDecoder::getInt(dataBytes, ref, 0);
      info.fileVersion = diamond::flatbufferDecoder::getInt(dataBytes, ref, 1);
    }
  }
  return info;
}

std::optional<metadata::FileMetadata> getFileMetadataFromFileURL(NSURL *url, NSError *_Nullable *_Nonnull error)
{
  BOOL isTemporalURL = NO;
  NSURL *bundleURL = [url origamiFileURL:&isTemporalURL error:error];
  if (*error) {
    return std::nullopt;
  }
  const auto metadata = _getMetadataFromFromFileURL(bundleURL, error);
  if (isTemporalURL) {
    NSError *tempError = nil;
    const BOOL removeSuccess = [[NSFileManager defaultManager] removeItemAtURL:bundleURL error:&tempError];
    if (!removeSuccess) {
      DCLogDebug(@"Couldn't delete tmp folder: %@", [tempError localizedDescription]);
    }
  }
  if (*error) {
    return std::nullopt;
  }
  return metadata;
}
} // namespace diamond::metadata

NS_ASSUME_NONNULL_END
