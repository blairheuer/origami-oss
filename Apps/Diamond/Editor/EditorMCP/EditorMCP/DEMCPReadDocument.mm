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

#import "DEMCPReadDocument.h"

#import <Common/DDocument.h>
#import <EditorLib/DEDocument.h>
#import <EditorLib/DEDocumentController.h>
#import <EditorLib/DEDocumentRegistry.h>
#import <EditorMCP/DEMCPOrigamiFile.h>
#import <Utils/DESafeAccess.h>

NS_ASSUME_NONNULL_BEGIN

/// Closed files being read. Nothing else holds their temporary documents until they finish reading.
static NSMutableSet<DEDocument *> *_readingDocuments()
{
  static NSMutableSet<DEDocument *> *documents;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    documents = [NSMutableSet set];
  });
  return documents;
}

/// Why `path` couldn't be read, with the underlying reason when there is one.
static NSString *_readError(NSString *_Nullable path, NSError *_Nullable error)
{
  NSString *const reason = error.localizedDescription;
  return reason.length > 0 ? [NSString stringWithFormat:@"Couldn't read %@: %@", path ?: @"(none)", reason]
                           : DEMCPOrigamiFileError(path);
}

void DEMCPReadDocument(NSDictionary<NSString *, id> *arguments,
                       DEDocumentController *documentController,
                       void (^completion)(DEDocument *_Nullable, NSString *_Nullable))
{
  // JSON null counts as not passed.
  const BOOL hasDocument = arguments[@"document"] != nil && arguments[@"document"] != NSNull.null;
  const BOOL hasPath = arguments[@"path"] != nil && arguments[@"path"] != NSNull.null;
  if (!hasDocument && !hasPath) {
    completion(nil,
               @"Missing `document` or `path`. Call list_documents for the open documents, or pass a .origami file.");
    return;
  }
  if (hasDocument && hasPath) {
    completion(nil, @"Pass document or path, not both.");
    return;
  }
  if (hasDocument) {
    NSString *const sessionIdentifier = DESafeString(arguments[@"document"]);
    DEDocument *const document = sessionIdentifier
      ? DESafeCastToClass([documentController.documentRegistry documentForSessionIdentifier:sessionIdentifier],
                          DEDocument)
      : nil;
    if (!document) {
      completion(nil,
                 [NSString stringWithFormat:@"Unknown document: %@. Call list_documents for the open documents.",
                                            sessionIdentifier ?: @"(none)"]);
      return;
    }
    completion(document, nil);
    return;
  }

  NSString *const path = DESafeString(arguments[@"path"]);
  NSString *const errorMessage = DEMCPOrigamiFileError(path);
  NSURL *const fileURL = DEMCPOrigamiFileURL(path);
  if (!fileURL) {
    completion(nil, errorMessage);
    return;
  }

  NSError *error = nil;
  DDocument *const file = [[DDocument alloc] initWithContentsOfURL:fileURL fileType:DOrigamiDocumentType error:&error];
  NSURL *const bundleURL = [DDocument randomTempURLForWriting];
  if (!file || ![file writeDiamondBundleToURL:bundleURL error:&error]) {
    [NSFileManager.defaultManager removeItemAtURL:bundleURL error:nil];
    completion(nil, _readError(path, error));
    return;
  }

  DEDocument *const document = [[DEDocument alloc] init];
  if (!document) {
    [NSFileManager.defaultManager removeItemAtURL:bundleURL error:nil];
    completion(nil, errorMessage);
    return;
  }
  document.readingCompletion = ^(DEDocument *loaded) {
    completion(loaded, nil);
    [loaded close];
    [_readingDocuments() removeObject:loaded];
    [NSFileManager.defaultManager removeItemAtURL:bundleURL error:nil];
  };
  [_readingDocuments() addObject:document];
  if (![document readFromURL:bundleURL ofType:DDiamondBundleDocumentType error:&error]) {
    document.readingCompletion = nil;
    [document close];
    [_readingDocuments() removeObject:document];
    [NSFileManager.defaultManager removeItemAtURL:bundleURL error:nil];
    completion(nil, _readError(path, error));
  }
}

NS_ASSUME_NONNULL_END
