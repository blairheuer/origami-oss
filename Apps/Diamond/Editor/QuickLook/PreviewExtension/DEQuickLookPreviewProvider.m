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

#import "DEQuickLookPreviewProvider.h"

#import "DEQuickLookPreviewMediaResolver.h"

@implementation DEQuickLookPreviewProvider

- (void)providePreviewForFileRequest:(QLFilePreviewRequest *)request
                   completionHandler:(void (^)(QLPreviewReply *_Nullable reply, NSError *_Nullable error))handler
{
  NSURL *previewMediaURL = [DEQuickLookPreviewMediaResolver preferredPreviewMediaURLForDocumentURL:request.fileURL];
  if (!previewMediaURL) {
    NSError *error =
      [NSError errorWithDomain:NSCocoaErrorDomain
                          code:NSFileNoSuchFileError
                      userInfo:@{NSLocalizedFailureReasonErrorKey : @"No Origami preview media is available."}];
    handler(nil, error);
    return;
  }

  handler([[QLPreviewReply alloc] initWithFileURL:previewMediaURL], nil);
}

@end
