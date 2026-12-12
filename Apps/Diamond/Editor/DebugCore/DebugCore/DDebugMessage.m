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

#import "DDebugMessage.h"

@implementation DDebugMessage

+ (instancetype)messageWithType:(DDebugMessageType)type content:(NSString *)content, ...
{
  va_list args;
  va_start(args, content);
  NSString *string = [[NSString alloc] initWithFormat:content arguments:args];
  va_end(args);
  DDebugMessage *const message = [self new];
  message->_type = type;
  message->_content = string;
  return message;
}

@end
