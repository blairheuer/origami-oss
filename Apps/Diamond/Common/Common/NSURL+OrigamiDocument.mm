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

#import "NSURL+OrigamiDocument.h"

#import <Common/DDocument.h>
#import <Utils/NSFileWrapper+PathDictionary.h>
#import <Utils/NSURL+TempDirectory.h>

#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wswitch-default"

#import <diamond/foundation/flatbuffers_verifier.h>
#import <diamond/foundation/graph_generated.h>

#pragma clang diagnostic pop

NS_ASSUME_NONNULL_BEGIN

static NSErrorDomain const DEOrigamiFileDomain = @"com.facebook.origami.file";
static const NSInteger kDEOrigamiErrorInvalidFile = 1;

@implementation NSURL (OrigamiDocument)

- (nullable NSURL *)origamiFileURL:(out BOOL *)isTemporal error:(out NSError *_Nullable *_Nullable)error
{
  NSString *documentType = [DDocument documentTypeForFileExtension:self.pathExtension];

  // If we have a origami file, we need to unzip it first
  if ([documentType isEqualToString:DOrigamiDocumentType]) {
    DDocument *zipDoc = [[DDocument alloc] initWithContentsOfURL:self fileType:DOrigamiDocumentType error:error];

    if (!zipDoc) {
      return nil;
    }

    // Decompress zip file to temp.
    NSURL *tempURL = [DDocument randomTempURLForWriting];
    if (![zipDoc writeDiamondBundleToURL:tempURL error:error]) {
      return nil;
    }

    // return our new temporal unzipped URL
    *isTemporal = YES;
    return tempURL;
  } else if ([documentType isEqualToString:DDiamondBundleDocumentType]) {
    return self;
  }

  // If we get here, means the file is not a .diamond nor .bundle file, so we return an Error.
  if (error) {
    *error = [NSError errorWithDomain:DEOrigamiFileDomain
                                 code:kDEOrigamiErrorInvalidFile
                             userInfo:@{NSLocalizedDescriptionKey : @"Invalid origami URL"}];
  }

  return nil;
}

- (std::vector<uint8_t>)serializedGraphFromOrigamiURL:(out NSError *_Nullable *_Nonnull)error
{
  std::vector<uint8_t> serializedGraph;
  BOOL isTemporal = NO;
  NSURL *url = [self origamiFileURL:&isTemporal error:error];
  if (!url || *error) {
    return serializedGraph;
  }

  NSFileWrapper *fileWrapper = [[NSFileWrapper alloc] initWithURL:url
                                                          options:NSFileWrapperReadingImmediate
                                                            error:error];
  if (*error) {
    return serializedGraph;
  }

  NSDictionary *serialized = [fileWrapper recursiveTransformToSerializedWithBaseURL:url];

  NSData *graphContents = serialized[@"graph"];
  const uint8_t *dataBytes = (const uint8_t *)graphContents.bytes;

  // Check if it's valid flatbuffer data
  auto verifier = dflatbuffers::OrigamiVerifier(dataBytes, graphContents.length);
  if (!diamond::engine::VerifyOrigamiFileBuffer(verifier)) {
    *error = [NSError errorWithDomain:DEOrigamiFileDomain
                                 code:kDEOrigamiErrorInvalidFile
                             userInfo:@{NSLocalizedDescriptionKey : @"Invalid origami file"}];

    // The buffer is not valid. Probably the data is corrupted
    return serializedGraph;
  }

  // Check that it has a file identifier and thus is new enough for us to read.
  if (!diamond::engine::OrigamiFileBufferHasIdentifier(dataBytes)) {
    *error = [NSError errorWithDomain:DEOrigamiFileDomain
                                 code:kDEOrigamiErrorInvalidFile
                             userInfo:@{NSLocalizedDescriptionKey : @"Not an origami file"}];
    return serializedGraph;
  }

  serializedGraph = std::vector<uint8_t>(dataBytes, dataBytes + graphContents.length);
  return serializedGraph;
}

@end

NS_ASSUME_NONNULL_END
