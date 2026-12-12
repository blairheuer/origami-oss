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

#import <ColorSyncManager/DEColorSyncManager.h>

NS_ASSUME_NONNULL_BEGIN

@interface DEColorSyncManager ()
- (instancetype)initPrivate;
@end

@implementation DEColorSyncManager

+ (instancetype)sharedManager
{
  static DEColorSyncManager *manager;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    manager = [[DEColorSyncManager alloc] initPrivate];
  });
  return manager;
}

- (instancetype)initPrivate
{
  return [super init];
}

- (void)updateColors:(void (^)(NSError *_Nullable))completionBlock
{
  completionBlock(nil);
}

- (void)presentRecoveryForError:(NSError *)error
{
}

@end

NS_ASSUME_NONNULL_END
