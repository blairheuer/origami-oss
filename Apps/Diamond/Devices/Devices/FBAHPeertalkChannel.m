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

#import "FBAHPeertalkChannel.h"

#import <peertalk/PTChannel.h>

#import "FBAHPeertalkPrivate.h"

@implementation FBAHPeertalkChannel {
  PTChannel *_channel;
  NSMutableDictionary *_receiversByFrameType;
}

@synthesize device = _device;

- (instancetype)initWithPeertalkChannel:(PTChannel *)channel device:(FBAHDevice *)device
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _channel = channel;
  _channel.ahChannel = self;
  _device = device;
  _receiversByFrameType = [NSMutableDictionary new];

  return self;
}

- (void)addReceiver:(id<FBAHChannelReceiver>)receiver forFrameType:(uint32_t)frameType
{
  NSParameterAssert(receiver);

  NSHashTable *receiversForFrameType = _receiversByFrameType[@(frameType)];
  if (!receiversForFrameType) {
    receiversForFrameType = [NSHashTable weakObjectsHashTable];
    _receiversByFrameType[@(frameType)] = receiversForFrameType;
  }

  [receiversForFrameType addObject:receiver];
}

- (void)removeReceiver:(id<FBAHChannelReceiver>)receiver forFrameType:(uint32_t)frameType
{
  NSHashTable *receiversForFrameType = _receiversByFrameType[@(frameType)];
  [receiversForFrameType removeObject:receiver];
}

- (NSSet *)receiversForFrameType:(uint32_t)frameType
{
  return [_receiversByFrameType[@(frameType)] setRepresentation];
}

- (void)dealloc
{
  [self disconnect];
  _channel.ahChannel = nil;
}

- (uint32_t)newTag
{
  return [_channel.protocol newTag];
}

- (void)sendFrameOfType:(uint32_t)frameType
                    tag:(uint32_t)tag
            withPayload:(dispatch_data_t)payload
               callback:(void (^)(NSError *error))callback
{
  [_channel sendFrameOfType:frameType tag:tag withPayload:payload callback:callback];
}

- (void)disconnect
{
  [_channel close];
}

@end
