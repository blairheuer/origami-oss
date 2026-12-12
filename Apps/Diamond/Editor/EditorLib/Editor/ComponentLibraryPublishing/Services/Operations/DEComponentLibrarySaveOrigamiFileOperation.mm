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

#import "DEComponentLibrarySaveOrigamiFileOperation.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Utils/NSError+DEAdditions.h>

@implementation DEComponentLibrarySaveOrigamiFileOperation {
  NSDocument *_currentOrigamiDocument;
}

- (instancetype)initWithDocument:(NSDocument *)document
{
  self = [super init];
  if (!self) {
    return nil;
  }
  _currentOrigamiDocument = document;
  return self;
}

- (void)start
{
  [super start];

  if (self.cancelled) {
    self.finished = YES;
    return;
  }

  self.executing = YES;

  if (!_currentOrigamiDocument.fileURL) {
    // Technically this should be impossible because the user is prompted to
    // save the document somewhere, before opening the wizard for the first time.
    // Also, the document is always saved each time "Publish" is pressed.
    // If this is reached, something is very wrong.
    DEReportMustFix(@"The document has not been saved before.");
    self.finished = YES;

    NSString *const errorDescription = NSLocalizedString(@"Failed to save origami file", nil);
    NSString *const failureReason = NSLocalizedString(
      @"The Current .origami file (represented as an NSDocument, or possibly DEDocument) did not have an existing fileURL. Which means it has never been saved before.",
      nil);
    NSString *const recoverySuggestion = NSLocalizedString(
      @"While this should be impossible at this point, please confirm that the user has saved the .origami file somewhere before attempting to publish a component library.",
      nil);
    NSError *const error = [NSError generateErrorWithDescription:errorDescription
                                                   failureReason:failureReason
                                              recoverySuggestion:recoverySuggestion
                                                     errorDomain:nil
                                                       errorCode:0];

    [self.delegate operation:self didFinishWithError:error];
    return;
  }

  [_currentOrigamiDocument saveDocument:nil];

  self.finished = YES;

  [self.delegate operation:self didFinishWithError:nil];
}

@end
