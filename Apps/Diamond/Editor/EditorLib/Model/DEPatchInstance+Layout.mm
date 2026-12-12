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

#import "DEPatchInstance+Layout.h"

#import <Model/DEPatchEditorData.h>

@implementation DEPatchInstance (Layout)

+ (CGRect)boundsOfPatches:(NSArray<DEPatchInstance *> *)patches
{
  static const CGFloat allowance = 10;

  CGRect extent = CGRectNull;
  for (DEPatchInstance *patch in patches) {
    if (patch.type != DEPatchTypeLayer) {
      CGPoint pt = patch.editorData.position;
      CGRect bounds = CGRectMake(pt.x - allowance, pt.y - allowance, 2 * allowance, 2 * allowance);

      extent = CGRectUnion(extent, bounds);
    }
  }
  if (CGRectIsNull(extent)) {
    return CGRectZero;
  }
  return extent;
}

@end
