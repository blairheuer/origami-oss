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

#import "DLeakDetector.h"

#import <DEReportObjC/DEReportObjC.h>

@implementation DLeakDetector

+ (void)monitor:(id<NSObject>)object
{
#if DEBUG
  // Check for leak by keeping a weak reference and seeing if it exists after 5 seconds. This gives time for any async operations, like a background save, to finish
  auto __weak weakObject = object;
  dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(5.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
    if (auto strongObject = weakObject) {
      DECReportMustFix(@"Potential leak: %@ existed after expected to be released!", strongObject);
    }
  });
#endif
}

+ (void)keepAliveUntilNowAndThenMonitorRelease:(id<NSObject>)object
{
  // We've done our job just by referencing object. If this is called from a block
  // then the block will have captured object.
  [self monitor:object];
}

@end
