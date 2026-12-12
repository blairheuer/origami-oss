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

#import "DEMCPToolAnswer.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Utils/DESafeAccess.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEMCPToolAnswer {
  DEMCPToolCompletion _Nullable _completion;
}

- (instancetype)initWithCompletion:(DEMCPToolCompletion)completion
{
  self = [super init];
  if (self) {
    _completion = [completion copy];
  }
  return self;
}

- (void)answer:(DEMCPToolResult *)result
{
  DEReportMustFixIfNotMainThread();
  DEMCPToolCompletion const completion = _completion;
  _completion = nil;
  DESafeCallBlock(completion, result);
}

@end

NS_ASSUME_NONNULL_END
