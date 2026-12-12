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

#import "NSURL+ImageScale.h"

#import <CoreGraphics/CoreGraphics.h>
#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@implementation NSURL (ImageScale)

- (CGFloat)scaleForImageURL
{
  __block CGFloat scale = 0;
  NSString *filename = self.lastPathComponent;
  NSString *fileNameWithoutExt = filename.stringByDeletingPathExtension;
  // Only supports scale up to @9x, but that should cover us for a while
  NSRegularExpression *suffixExpression =
    [[NSRegularExpression alloc] initWithPattern:@"@[0-9]x" options:NSRegularExpressionCaseInsensitive error:nil];
  [suffixExpression
    enumerateMatchesInString:fileNameWithoutExt
                     options:0
                       range:NSMakeRange(0, fileNameWithoutExt.length)
                  usingBlock:^(NSTextCheckingResult *_Nullable result, NSMatchingFlags flags, BOOL *_Nonnull stop) {
                    scale = [[fileNameWithoutExt substringWithRange:result.range] substringWithRange:NSMakeRange(1, 1)]
                              .floatValue;
                    *stop = YES;
                  }];
  return scale;
}

@end

NS_ASSUME_NONNULL_END
