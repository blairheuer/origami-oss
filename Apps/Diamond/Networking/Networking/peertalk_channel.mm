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

#import "peertalk_channel.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Log/DLog.h>
#import <dispatch/dispatch.h>

using namespace diamond;

@implementation FBAHRemoteChannelReceiver {
  id<FBAHChannel> _channel;
  diamond::IRemoteChannel *_cppChannel;
}

- (instancetype)initWithChannel:(id<FBAHChannel>)channel
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _channel = channel;
  [_channel addReceiver:self forFrameType:FBAHFrameTypeSendMirroringBytes];

  DLogDebug(@"making peertalk impl for channel %@", channel);

  return self;
}

- (void)setCPPChannel:(diamond::IRemoteChannel *)cppChannel
{
  _cppChannel = cppChannel;
}

- (void)disconnect
{
  [_channel disconnect];
  _cppChannel = nil;
}

- (void)dealloc
{
  DLogDebug(@"peer talk impl went away");
}

- (void)send:(unsigned char *)data length:(size_t)length
{
  if (!_channel) {
    return;
  }
  dispatch_data_t payload = dispatch_data_create(data, length, nil, DISPATCH_DATA_DESTRUCTOR_DEFAULT);
  [_channel sendFrameOfType:FBAHFrameTypeSendMirroringBytes
                        tag:[_channel newTag]
                withPayload:payload
                   callback:^(NSError *error) {
                     if (error) {
                       DECReportWarning(@"error sending peertalk packet %@", error);
                     }
                   }];
}

- (void)ioFrameChannel:(PTChannel *)channel didEndWithError:(NSError *)error
{
  if (channel == _channel) {
    _cppChannel->disconnect(); // re-entrantly calls -disconnect.
    _channel = nil;
    DEReportMustFix(@"lost our connected channel: %@ %@", channel, error);
  }
}

- (void)channel:(id<FBAHChannel>)channel
  receivedMessage:(uint32_t)type
              tag:(uint32_t)tag
             data:(unsigned char *)data
           length:(size_t)length
{
  if (_cppChannel) {
    _cppChannel->receiveWire(data, length);
  }
}

@end
