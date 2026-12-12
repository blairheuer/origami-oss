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

#import "DDebugAsyncLog.h"

#import <DEReportObjC/DEReportObjC.h>
#import <DebugCore/DDebugConsoleOutput.h>

@implementation DDebugAsyncLog {
  NSMutableArray<DDebugMessage *> *_messages;
  dispatch_queue_t _serialQueue;
}

- (instancetype)init
{
  self = [super init];
  if (!self) {
    return nil;
  }
  _messages = [NSMutableArray array];
  _serialQueue = dispatch_queue_create("com.debug.asyncLog", DISPATCH_QUEUE_SERIAL);
  DEMarkQueue(_serialQueue);
  return self;
}

- (void)logWithType:(DDebugMessageType)type message:(NSString *)message, ...
{
  va_list args;
  va_start(args, message);
  NSString *string = [[NSString alloc] initWithFormat:message arguments:args];
  va_end(args);
  [self logMessage:[DDebugMessage messageWithType:type content:@"%@", string]];
}

- (void)logMessage:(DDebugMessage *)message
{
  // This shouldn't happen, but just in case we don't want to dispatch sync
  if (DEIsOnMarkedQueue(_serialQueue)) {
    [self->_messages addObject:message];
    return;
  }
  __weak __typeof(self) weakSelf = self;
  dispatch_sync(_serialQueue, ^{
    __typeof(self) strongSelf = weakSelf;
    if (strongSelf) {
      [strongSelf->_messages addObject:message];
    }
  });
}

- (void)logNewLine
{
  [self logWithType:DDebugMessageTypeNormal message:@"\n"];
}

- (void)flushLogWithOutput:(id<DDebugConsoleOutput>)output
{
  DEReportMustFixIfNotMainThread();
  // We add messages to this array on our consistency queue. This will keep a strong
  // reference while we print out the messages
  __block NSMutableArray<DDebugMessage *> *currentMessages = [NSMutableArray new];
  dispatch_sync(_serialQueue, ^{
    [currentMessages addObjectsFromArray:_messages];
    // Clear our log cache here while on the consistency queue
    [_messages removeAllObjects];
  });
  // Enumerate and print out the messages we grabbed from our consistency queue
  for (DDebugMessage *const message in currentMessages) {
    switch (message.type) {
      case DDebugMessageTypeNormal: {
        [output writeLine:message.content];
        break;
      }
      case DDebugMessageTypeInfo: {
        [output writeInfo:@"%@", message.content];
        break;
      }
      case DDebugMessageTypeWarning: {
        [output writeWarning:@"%@", message.content];
        break;
      }
      case DDebugMessageTypeError: {
        [output writeError:@"%@", message.content];
        break;
      }
      case DDebugMessageTypeSuccess: {
        [output writeSuccess:@"%@", message.content];
        break;
      }
      default:
        // We're in our logging code, so don't log something additional -- just no-op
        break;
    }
  }
}

@end
