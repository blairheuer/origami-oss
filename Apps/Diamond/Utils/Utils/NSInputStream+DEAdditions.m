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

#import "NSInputStream+DEAdditions.h"

@implementation NSInputStream (DEAdditions)

- (BOOL)streamToPath:(NSString *)path error:(NSError **)outError
{
  [self open];

  if (![self hasBytesAvailable]) {
    [self close];
    return NO;
  }

  if (![[NSFileManager defaultManager] fileExistsAtPath:path isDirectory:nil]) {
    [[NSFileManager defaultManager] createFileAtPath:path contents:nil attributes:nil];
  }

  NSOutputStream *stream = [NSOutputStream outputStreamToFileAtPath:path append:NO];
  [stream open];

  uint8_t buffer[4096];
  while (self.hasBytesAvailable) {
    NSInteger readLength = [self read:buffer maxLength:sizeof(buffer)];
    if (readLength > 0) {
      [stream write:buffer maxLength:readLength];
    }
  }

  [stream close];
  [self close];

  return YES;
}

@end
