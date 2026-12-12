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

#import "DEMouseDownGestureRecognizer.h"

#import <ViewUtils/DESimpleClickGestureRecognizer.h>

@implementation DEMouseDownGestureRecognizer

- (instancetype)initWithTarget:(nullable id)target action:(nullable SEL)action
{
  self = [super initWithTarget:target action:action];
  if (!self) {
    return nil;
  }

  self.minimumPressDuration = 1. / 60.;
  self.numberOfTouchesRequired = 1;

  return self;
}

- (BOOL)canPreventGestureRecognizer:(NSGestureRecognizer *)preventedGestureRecognizer
{
  return [preventedGestureRecognizer isKindOfClass:[DEMouseDownGestureRecognizer class]] ||
    [preventedGestureRecognizer isKindOfClass:[DESimpleClickGestureRecognizer class]];
}

@end
