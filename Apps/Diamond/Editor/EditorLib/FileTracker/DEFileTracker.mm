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

#import "DEFileTracker.h"

#import <Model/DEIdentifier.h>

#import "DEFileTrackerThread.h"

@implementation DEFileTracker {
  DEFileTrackerThread *_thread;
}

- (instancetype)init
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _thread = [[DEFileTrackerThread alloc] init];
  [_thread start];

  return self;
}

- (void)startTrackingFileURL:(NSURL *)fileURL
               forResourceID:(DEIdentifier)resourceID
                withCallback:(DEFileTrackerCallback)callback
{
  DEFileTrackerInfo *info = [[DEFileTrackerInfo alloc] initWithFileURL:fileURL resourceID:resourceID callback:callback];
  [_thread performSelector:@selector(startTracking:) onThread:_thread withObject:info waitUntilDone:NO];
}

- (void)stopTrackingFileURL:(NSURL *)fileURL forResourceID:(DEIdentifier)resourceID
{
  DEFileTrackerInfo *info = [[DEFileTrackerInfo alloc] initWithFileURL:fileURL resourceID:resourceID callback:nil];
  [_thread performSelector:@selector(stopTracking:) onThread:_thread withObject:info waitUntilDone:NO];
}

- (void)performBlockOnThread:(void (^)())block
{
  [_thread performSelector:@selector(performBlock:) onThread:_thread withObject:[block copy] waitUntilDone:NO];
}

- (void)dealloc
{
  [_thread performSelector:@selector(cancel) onThread:_thread withObject:nil waitUntilDone:NO];
}

@end
