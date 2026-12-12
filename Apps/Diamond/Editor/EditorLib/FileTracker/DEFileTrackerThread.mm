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

#import "DEFileTrackerThread.h"

#import "DEFileTrackerInfo.h"

NSTimeInterval kDEFileTrackerLatencyInSeconds = 1;

#pragma mark - Private API Interface

@interface DEFileTrackerThread ()

- (NSArray *)infosForPath:(NSString *)path;

@end

#pragma mark - Helper Functions

static const void *stream_retain_callback(CFAllocatorRef allocator, const void *value)
{
  FSEventStreamRetain((FSEventStreamRef)value);
  return value;
}

static void stream_release_callback(CFAllocatorRef allocator, const void *value)
{
  FSEventStreamRelease((FSEventStreamRef)value);
}

static void stream_callback(ConstFSEventStreamRef stream,
                            void *clientCallBackInfo,
                            size_t numEvents,
                            void *eventPaths,
                            const FSEventStreamEventFlags eventFlags[],
                            const FSEventStreamEventId eventIds[])
{
  // NOTE: This currently just naively looks for any update about the paths and forwards on that an update
  // happened. This needs to become much smarter over time by doing things like following moves and renames.
  DEFileTrackerThread *thread = (__bridge DEFileTrackerThread *)clientCallBackInfo;

  NSArray *paths = (__bridge NSArray *)eventPaths;
  [paths enumerateObjectsUsingBlock:^(NSString *path, NSUInteger idx, BOOL *stop) {
    [[thread infosForPath:path.stringByStandardizingPath]
      enumerateObjectsUsingBlock:^(DEFileTrackerInfo *info, NSUInteger infoIdx, BOOL *infoStop) {
        info.callback(info.fileURL);
      }];
  }];
}

static void context_info_release(const void *info)
{
  CFBridgingRelease(info);
}

#pragma mark - DEFileTrackerThread

@implementation DEFileTrackerThread {
  NSMutableDictionary *_infosByPathAndIdentifier;
  CFMutableDictionaryRef _streams;
}

- (instancetype)init
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _infosByPathAndIdentifier = [NSMutableDictionary new];

  CFDictionaryValueCallBacks valueCallbacks = {
    .retain = stream_retain_callback,
    .release = stream_release_callback,
  };

  _streams = CFDictionaryCreateMutable(NULL, 0, &kCFTypeDictionaryKeyCallBacks, &valueCallbacks);

  return self;
}

- (void)dealloc
{
  CFRelease(_streams);
  _streams = nil;
}

#pragma mark - Public API

- (void)startTracking:(DEFileTrackerInfo *)info
{
  // TODO: We need to somehow indicate that we cannot find the file and won't be tracking it live.
  NSString *filePath = [info.fileURL.path stringByStandardizingPath];
  if (![[NSFileManager defaultManager] fileExistsAtPath:filePath]) {
    return;
  }

  FSEventStreamContext context = {
    .info = (void *)CFBridgingRetain(self),
    .release = &context_info_release,
  };

  FSEventStreamRef stream = FSEventStreamCreate(kCFAllocatorDefault, // allocator
                                                &stream_callback, // callback
                                                &context, // callback info
                                                (__bridge CFArrayRef) @[ filePath ], // paths to watch
                                                kFSEventStreamEventIdSinceNow, // since when
                                                kDEFileTrackerLatencyInSeconds, // latency in seconds
                                                kFSEventStreamCreateFlagUseCFTypes | kFSEventStreamCreateFlagWatchRoot |
                                                  kFSEventStreamCreateFlagFileEvents);

  FSEventStreamScheduleWithRunLoop(stream, CFRunLoopGetCurrent(), kCFRunLoopDefaultMode);
  FSEventStreamStart(stream);

  [self addInfo:info];

  CFDictionarySetValue(_streams, (__bridge CFURLRef)info.fileURL, stream);
}

- (void)stopTracking:(DEFileTrackerInfo *)info
{
  CFURLRef fileURL = (__bridge CFURLRef)info.fileURL;

  FSEventStreamRef stream = (FSEventStreamRef)CFDictionaryGetValue(_streams, fileURL);
  if (stream) {
    FSEventStreamStop(stream);
    FSEventStreamInvalidate(stream);
    FSEventStreamRelease(stream);

    CFDictionaryRemoveValue(_streams, fileURL);

    [self removeInfo:info];
  }
}

- (void)performBlock:(void (^)())block
{
  block();
}

#pragma mark - Private API

- (void)addInfo:(DEFileTrackerInfo *)info
{
  NSString *const filePath = [info.fileURL.path stringByStandardizingPath];
  if (!_infosByPathAndIdentifier[filePath]) {
    _infosByPathAndIdentifier[filePath] = [NSMutableDictionary new];
  }
  _infosByPathAndIdentifier[filePath][@(info.resourceID)] = info;
}

- (void)removeInfo:(DEFileTrackerInfo *)info
{
  NSString *const filePath = [info.fileURL.path stringByStandardizingPath];
  [_infosByPathAndIdentifier[filePath] removeObjectForKey:@(info.resourceID)];
}

- (NSArray *)infosForPath:(NSString *)path
{
  NSArray *infos;

  NSMutableDictionary *infosByID = _infosByPathAndIdentifier[path];
  if (infosByID) {
    infos = [infosByID allValues];
  }
  return infos;
}

#pragma mark - Thread

- (void)main
{
  NSRunLoop *myRunLoop = [NSRunLoop currentRunLoop];

  // Add a no-op timer to the run loop so that it won't return immediately when there are no files being tracked.
  NSTimer *keepAliveTimer = [NSTimer timerWithTimeInterval:3600
                                                    target:self
                                                  selector:@selector(noOp)
                                                  userInfo:nil
                                                   repeats:YES];
  [myRunLoop addTimer:keepAliveTimer forMode:NSRunLoopCommonModes];

  while (!self.isCancelled) {
    @autoreleasepool {
      [myRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:1]];
    }
  }
}

- (void)noOp
{
}

@end
