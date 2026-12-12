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

#import "DESystemBuilderWriteColorStyleOperation.h"

#import <ComponentLibraryCommon/DESystemFileMakerConstants.h>

#import "DESystemMakerModel.h"

@implementation DESystemBuilderWriteColorStyleOperation

- (void)start
{
  [super start];

  if (self.cancelled) {
    self.finished = YES;
    return;
  }

  self.executing = YES;
  NSString *name = NSLocalizedString(@"Writing Color Styles", nil);

  // Will show as a spinner
  [self.delegate reportInformation:name logLevel:DESystemBuilderLogLevelIndeterminate];

  NSError *serializeError = nil;
  NSDictionary<NSString *, id> *infoRepresentation = self.model.colorKit;
  NSData *infoData = [NSJSONSerialization dataWithJSONObject:infoRepresentation options:0 error:&serializeError];
  if (!infoData && serializeError) {
    self.finished = YES;
    [self.delegate reportInformation:serializeError.localizedDescription logLevel:DESystemBuilderLogLevelCriticalError];
    return;
  }

  BOOL validated = [self.class validateJSON:infoRepresentation withSchema:@"colorkit-schema.json"];
  if (!validated) {
    [self.delegate reportInformation:@"Cannot read Color Styles JSON" logLevel:DESystemBuilderLogLevelCriticalError];
  } else {
    // Write the data
    [infoData writeToURL:[self.tempURL URLByAppendingPathComponent:DESystemFileMakerColorFileName] atomically:YES];
    [self.delegate reportInformation:name logLevel:DESystemBuilderLogLevelSuccess];
  }
  self.finished = YES;
}

@end
