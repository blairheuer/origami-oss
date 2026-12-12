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

#import "DESystemBuilderCreateDirectoryOperation.h"

@implementation DESystemBuilderCreateDirectoryOperation {
  NSString *_directoryName;
}

- (instancetype)initWithTempURL:(NSURL *)tempURL
                  directoryName:(NSString *)directory
                     makerModel:(DESystemMakerModel *)makerModel
{
  self = [super initWithTempURL:tempURL makerModel:makerModel];
  if (!self) {
    return nil;
  }

  _directoryName = [directory copy];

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

  NSURL *URLToCreate = [self.tempURL URLByAppendingPathComponent:_directoryName];
  NSError *error = nil;
  if (![[NSFileManager defaultManager] createDirectoryAtURL:URLToCreate
                                withIntermediateDirectories:YES
                                                 attributes:nil
                                                      error:&error] &&
      error) {
    [self.delegate reportInformation:error.localizedDescription logLevel:DESystemBuilderLogLevelCriticalError];
  }

  self.finished = YES;
}

@end
