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

#import "DEMCPBridgeSocketInstanceProvider.h"

#import <errno.h>
#import <signal.h>
#import <sys/socket.h>
#import <sys/un.h>
#import <unistd.h>

#import <MCPBridgeCore/DEMCPBridgeSocketInstance.h>

NS_ASSUME_NONNULL_BEGIN

#pragma mark - DEMCPBridgeSocketInstanceProvider

@implementation DEMCPBridgeSocketInstanceProvider {
  NSString *_directoryPath;
  NSMutableDictionary<NSString *, DEMCPBridgeSocketInstance *> *_instancesByPath;
}

- (instancetype)initWithDirectoryPath:(NSString *)directoryPath
{
  self = [super init];
  if (self) {
    _directoryPath = [directoryPath copy];
    _instancesByPath = [NSMutableDictionary dictionary];
  }
  return self;
}

- (NSArray<id<DEMCPBridgeInstance>> *)currentInstances
{
  NSMutableDictionary<NSString *, NSDate *> *const launchDatesByPath = [NSMutableDictionary dictionary];
  for (NSString *name in [NSFileManager.defaultManager contentsOfDirectoryAtPath:_directoryPath error:nil] ?: @[]) {
    if (![name.pathExtension isEqualToString:@"sock"]) {
      continue;
    }
    NSString *const path = [_directoryPath stringByAppendingPathComponent:name];
    if (![self _isProcessRunningForSocketName:name]) {
      unlink(path.fileSystemRepresentation);
      continue;
    }
    NSDate *const date = [NSFileManager.defaultManager attributesOfItemAtPath:path error:nil].fileModificationDate;
    launchDatesByPath[path] = date ?: [NSDate distantPast];
  }

  for (NSString *path in _instancesByPath.allKeys) {
    if (!launchDatesByPath[path]) {
      [_instancesByPath[path] close];
      [_instancesByPath removeObjectForKey:path];
    }
  }

  NSArray<NSString *> *const paths =
    [launchDatesByPath keysSortedByValueUsingComparator:^NSComparisonResult(NSDate *a, NSDate *b) {
      return [b compare:a];
    }];
  NSMutableArray<id<DEMCPBridgeInstance>> *const instances = [NSMutableArray arrayWithCapacity:paths.count];
  for (NSString *path in paths) {
    DEMCPBridgeSocketInstance *instance =
      _instancesByPath[path] ?: [DEMCPBridgeSocketInstance instanceConnectedToPath:path];
    if (instance) {
      _instancesByPath[path] = instance;
      [instances addObject:instance];
    }
  }
  return instances;
}

- (void)invalidateInstance:(id<DEMCPBridgeInstance>)instance
{
  for (NSString *path in [_instancesByPath allKeysForObject:instance]) {
    [_instancesByPath[path] close];
    [_instancesByPath removeObjectForKey:path];
  }
}

- (BOOL)_isProcessRunningForSocketName:(NSString *)name
{
  const pid_t pid = static_cast<pid_t>(name.stringByDeletingPathExtension.intValue);
  if (pid <= 0) {
    return NO;
  }
  return kill(pid, 0) == 0 || errno == EPERM;
}

@end

NS_ASSUME_NONNULL_END
