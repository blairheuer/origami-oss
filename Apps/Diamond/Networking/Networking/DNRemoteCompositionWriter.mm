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

#import "DNRemoteCompositionWriter.h"

#import <set>

#import <Common/DDocument.h>
#import <Devices/FBAHChannel.h>
#import <EngineAPI/CompositionAPI.h>
#import <EngineTypeAdapter/objc_interop.h>
#import <diamond/LiveSocket/FBAHConstant.h>
#import <diamond/foundation/resource_file.h>
#import <folly/container/F14Map.h>

NSString *const DNRemoteCompositionWriterErrorDomain = @"DNRemoteCompositionWriterErrorDomain";

using namespace diamond::engine;

@interface DNRemoteCompositionWriter () <FBAHChannelReceiver> {
  folly::F14FastMap<String, ResourceFile> _resourceFilesByName;
  folly::F14FastMap<String, ResourceFile> _resourceFilesWithoutDataByName;
  id<FBAHChannel> _sendingChannel;
  String _preferredFileName;
  NSData *_graphData;
  // Used for sending over .origami files
  NSData *_origamiFileData;
  NSString *_fileType;

  dispatch_queue_t _resourceSendQueue;
}
@property (nonatomic, copy) void (^completionBlock)(NSError *);
@end

@implementation DNRemoteCompositionWriter

- (instancetype)initWithCompositionFileWrapper:(NSFileWrapper *)wrapper forFileType:(NSString *)type
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _preferredFileName = diamond::fromNSString(wrapper.preferredFilename);
  _fileType = type;
  if ([type isEqualToString:DDiamondBundleDocumentType]) {
    _graphData = [wrapper.fileWrappers[@"graph"] regularFileContents];
    [self _findResourcesRecursivelyFromFileWrapper:wrapper currentPath:@""];
  } else {
    _origamiFileData = [wrapper regularFileContents];
  }

  return self;
}

- (void)sendCompositionOverChannel:(id<FBAHChannel>)channel completion:(void (^)(NSError *))completion
{
  NSParameterAssert(channel);

  // Only allow one composition to be sent
  if (_sendingChannel) {
    if (completion) {
      NSDictionary *userInfo = @{NSLocalizedDescriptionKey : @"A composition is already being sent"};
      completion([NSError errorWithDomain:DNRemoteCompositionWriterErrorDomain code:0 userInfo:userInfo]);
      return;
    }
  }

  if (completion) {
    _completionBlock = [completion copy];
  }
  _sendingChannel = channel;
  _resourceSendQueue = dispatch_queue_create("com.fb.Diamond.composition-send-queue", DISPATCH_QUEUE_SERIAL);

  // Add a receiver for the completion response message
  [_sendingChannel addReceiver:self forFrameType:diamond::FBAHFrameTypeReceivedCompositionResponse];

  if (self->_fileType == DOrigamiDocumentType) {
    [self _sendReadyToReceiveCompositionData];
    [self _sendOrigamiFileInChunks];
  } else {
    [self _sendComposition];
  }
}

#pragma mark - Helpers

- (void)_findResourcesRecursivelyFromFileWrapper:(NSFileWrapper *)rootWrapper currentPath:(NSString *)currentPath
{
  for (NSString *key in rootWrapper.fileWrappers) {
    if ([key isEqualToString:@"graph"]) {
      continue;
    }

    NSFileWrapper *wrapper = rootWrapper.fileWrappers[key];
    if (wrapper.isDirectory) {
      NSString *nextPath = [currentPath stringByAppendingPathComponent:key];
      [self _findResourcesRecursivelyFromFileWrapper:wrapper currentPath:nextPath];
    } else if (wrapper.isRegularFile) {
      String resourceName = diamond::fromNSString([currentPath stringByAppendingPathComponent:key]);

      ResourceFile file = {
        .type = ResourceFileType::MAIN,
        .data = std::vector<uint8_t>((uint8_t *)wrapper.regularFileContents.bytes,
                                     (uint8_t *)wrapper.regularFileContents.bytes + wrapper.regularFileContents.length),
        .cacheFileName = resourceName,
      };

      _resourceFilesByName[resourceName] = file;
      _resourceFilesWithoutDataByName[resourceName] = file.withoutData();
    }
  }
}

- (void)_sendComposition
{
  dispatch_async(_resourceSendQueue, ^{
    const uint8_t *bytes = (uint8_t *)[self->_graphData bytes];
    std::vector<uint8_t> graphData;
    graphData.assign(bytes, bytes + [self->_graphData length]);

    WireReceiveCompositionRequest request = {.compositionName = self->_preferredFileName,
                                             .graphData = graphData,
                                             .resources = self->_resourceFilesWithoutDataByName};

    unsigned char *tempBuffer = NULL;
    size_t bufferSize = 0;
    diamond::serialize(request, bufferSize, tempBuffer);

    dispatch_data_t data = dispatch_data_create(tempBuffer, bufferSize, nil, DISPATCH_DATA_DESTRUCTOR_FREE);
    __weak DNRemoteCompositionWriter *weakSelf = self;
    [self->_sendingChannel sendFrameOfType:diamond::FBAHFrameTypeReceiveCompositionData
                                       tag:0
                               withPayload:data
                                  callback:^(NSError *error) {
                                    if (error) {
                                      dispatch_async(dispatch_get_main_queue(), ^{
                                        auto strongSelf = weakSelf;
                                        if (strongSelf == nil) {
                                          return;
                                        }
                                        if (strongSelf->_completionBlock) {
                                          strongSelf->_completionBlock(error);
                                          strongSelf->_completionBlock = nil;
                                        }
                                      });
                                    }
                                  }];
    [self _sendResources];
  });
}

- (void)_sendResources
{
  BOOL __block hasFailed = NO;
  auto __weak weakSelf = self;
  void (^sendFn)(String, String, ResourceFile, SizeType) =
    ^(String compositionName, String resourceName, ResourceFile resourceFile, SizeType byteOffset) {
      auto strongSelf = weakSelf;
      if (!strongSelf) {
        return;
      }

      WireReceiveCompositionResourceRequest request = {
        .compositionName = compositionName,
        .resourceName = resourceName,
        .resourceSize = resourceFile.data.size(),
        .resourceFile = resourceFile.withDataInRange(byteOffset, ResourceChunkSize),
      };

      unsigned char *tempBuffer = NULL;
      size_t bufferSize = 0;
      diamond::serialize(request, bufferSize, tempBuffer);

      dispatch_data_t data = dispatch_data_create(tempBuffer, bufferSize, nil, DISPATCH_DATA_DESTRUCTOR_FREE);
      [strongSelf->_sendingChannel sendFrameOfType:diamond::FBAHFrameTypeReceiveCompositionResource
                                               tag:0
                                       withPayload:data
                                          callback:^(NSError *error) {
                                            if (error) {
                                              hasFailed = true;
                                              dispatch_async(dispatch_get_main_queue(), ^{
                                                DNRemoteCompositionWriter *strongSelf2 = weakSelf;
                                                if (!strongSelf2) {
                                                  return;
                                                }
                                                if (strongSelf2->_completionBlock) {
                                                  strongSelf2->_completionBlock(error);
                                                  strongSelf2->_completionBlock = nil;
                                                }
                                              });
                                            }
                                          }];
    };

  String compositionName = _preferredFileName;
  for (auto it : _resourceFilesByName) {
    String resourceName = it.first;
    ResourceFile resourceFile = it.second;
    SizeType byteOffset = 0;

    if (resourceFile.data.empty()) {
      // Send this as a blank file as the prototype still expects it, even without data
      sendFn(compositionName, resourceName, resourceFile, byteOffset);
    } else {
      // Send the file in multiple chunks
      while (byteOffset < resourceFile.data.size()) {
        // If we've failed then bail early
        if (hasFailed) {
          return;
        }
        sendFn(compositionName, resourceName, resourceFile, byteOffset);
        byteOffset += ResourceChunkSize;
      }
    }
  }
}

- (void)_sendOrigamiFileInChunks
{
  // Max ADB data = 1048576 bytes
  const SizeType androidChunkSize = 1048000;
  SizeType origamiFileSize = [self->_origamiFileData length];
  auto __weak weakSelf = self;

  void (^sendFn)(SizeType) = ^(SizeType currentOffset) {
    // Tweak range if we're close to end of the file
    SizeType offsetEnd = (currentOffset + androidChunkSize);
    SizeType range = androidChunkSize;
    if (offsetEnd > origamiFileSize) {
      range = origamiFileSize - currentOffset;
    }

    NSData *chunkData = [self->_origamiFileData subdataWithRange:NSMakeRange(currentOffset, range)];
    const uint8_t *bytes = static_cast<const uint8_t *>([chunkData bytes]);
    std::vector<uint8_t> fileChunk;
    fileChunk.assign(bytes, bytes + [chunkData length]);
    WireReceiveCompositionRequest request = {
      .compositionName = self->_preferredFileName,
      .origamiFileSize = [self->_origamiFileData length],
      .origamiFileData = fileChunk,
    };

    unsigned char *tempBuffer = NULL;
    size_t bufferSize = 0;
    diamond::serialize(request, bufferSize, tempBuffer);
    dispatch_data_t data = dispatch_data_create(tempBuffer, bufferSize, nil, DISPATCH_DATA_DESTRUCTOR_FREE);
    [self->_sendingChannel sendFrameOfType:diamond::FBAHFrameTypeReceiveCompositionData
                                       tag:0
                               withPayload:data
                                  callback:^(NSError *error) {
                                    if (error) {
                                      dispatch_async(dispatch_get_main_queue(), ^{
                                        auto strongSelf = weakSelf;
                                        if (!strongSelf) {
                                          return;
                                        }
                                        if (strongSelf->_completionBlock) {
                                          strongSelf->_completionBlock(error);
                                          strongSelf->_completionBlock = nil;
                                        }
                                      });
                                    }
                                  }];
  };

  dispatch_async(_resourceSendQueue, ^{
    SizeType offset = 0;
    while (offset < origamiFileSize) {
      sendFn(offset);
      offset += androidChunkSize;
    }
  });
}

- (void)_sendReadyToReceiveCompositionData
{
  auto __weak weakSelf = self;
  [self->_sendingChannel sendFrameOfType:diamond::FBAHFrameTypeReadyToReceiveCompositionData
                                     tag:0
                             withPayload:nil
                                callback:^(NSError *error) {
                                  if (error) {
                                    dispatch_async(dispatch_get_main_queue(), ^{
                                      auto strongSelf = weakSelf;
                                      if (!strongSelf) {
                                        return;
                                      }
                                      if (strongSelf->_completionBlock) {
                                        strongSelf->_completionBlock(error);
                                        strongSelf->_completionBlock = nil;
                                      }
                                    });
                                  }
                                }];
}

#pragma mark - FBAHChannelReceiver

- (void)channel:(id<FBAHChannel>)channel
  receivedMessage:(uint32_t)type
              tag:(uint32_t)tag
             data:(unsigned char *)data
           length:(size_t)length
{
  [channel removeReceiver:self forFrameType:diamond::FBAHFrameTypeReceivedCompositionResponse];
  if (_completionBlock) {
    _completionBlock(nil);
    _completionBlock = nil;
  }
}

@end
