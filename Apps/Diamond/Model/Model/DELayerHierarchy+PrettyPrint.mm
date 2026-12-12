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

#import "DELayerHierarchy+PrettyPrint.h"

#import <Model/DELayer.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchModel.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DELayerHierarchy (PrettyPrint)

- (NSString *)prettyPrintWithPatchGraph:(DEPatchGraph *)patchGraph
{
  NSMutableString *result = [NSMutableString string];
  [result appendString:@"Layer Hierarchy:\n"];
  [result appendString:@"================\n"];

  __block NSUInteger index = 1;

  [self enumerateChildren:^(DELayer *child, DELayer *parent, DELayer *maskedBy, NSUInteger level, BOOL *stop) {
    // Get the patch for this layer to find the display name
    DEPatchInstance *patch = [patchGraph findPatchWithIdentifier:child.identifier];
    NSString *displayName = patch.name ?: @"<unnamed>";

    // Create indentation based on hierarchy level
    NSMutableString *indent = [NSMutableString string];
    for (NSUInteger i = 0; i < level; i++) {
      [indent appendString:@"  "];
    }

    // Add mask indicator if this layer is masked
    NSString *maskIndicator = maskedBy ? @" [MASKED]" : @"";

    // Format: index. indent + "Display Name" (ID: identifier)
    [result appendFormat:@"%lu. %@\"%@\" (ID: %llu)%@\n",
                         (unsigned long)index++,
                         indent,
                         displayName,
                         child.identifier,
                         maskIndicator];
  }];

  if (index == 1) {
    [result appendString:@"(No layers found)\n"];
  }

  return [result copy];
}

@end

NS_ASSUME_NONNULL_END
