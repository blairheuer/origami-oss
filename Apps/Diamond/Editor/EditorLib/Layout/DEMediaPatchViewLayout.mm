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

#import "DEMediaPatchViewLayout.h"

#import <EditorLib/DEPatchViewLayout+Styling.h>
#import <EditorLib/DEPortViewLayout.h>
#import <Utils/CGGeometry+DAdditions.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEMediaPatchViewLayout

- (CGPoint)originForPortLayoutInParent:(DEPortViewLayout *)layout
{
  CGPoint y = CGPointMake(0, -kPatchComponentSpacingAbovePorts);
  return ((layout.frame.origin + self.frame.origin) + self.portContainerViewFrame.origin) + y;
}

@end

NS_ASSUME_NONNULL_END
