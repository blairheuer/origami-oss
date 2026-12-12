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

#import <Foundation/Foundation.h>

@class FBAHDevice;
@protocol FBAHChannelReceiver;

@protocol FBAHChannel <NSObject>

@property (atomic, strong) FBAHDevice *device;

- (void)sendFrameOfType:(uint32_t)frameType
                    tag:(uint32_t)tag
            withPayload:(dispatch_data_t)payload
               callback:(void (^)(NSError *error))callback;

- (void)addReceiver:(id<FBAHChannelReceiver>)receiver forFrameType:(uint32_t)frameType;

- (void)removeReceiver:(id<FBAHChannelReceiver>)receiver forFrameType:(uint32_t)frameType;

- (NSSet *)receiversForFrameType:(uint32_t)frameType;

- (uint32_t)newTag;

- (void)disconnect;

@end

@protocol FBAHChannelReceiver <NSObject>

- (void)channel:(id<FBAHChannel>)channel
  receivedMessage:(uint32_t)type
              tag:(uint32_t)tag
             data:(unsigned char *)data
           length:(size_t)length;

@end
