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

#import "DYContainerView.h"

@interface DYContainerView ()
@property (nonatomic, readonly) DYContainer *root;
@property (nonatomic, readonly) DYView *rootView;
@end
@implementation DYContainerView

- (instancetype)initWithFrame:(CGRect)rect
{
  self = [super initWithFrame:rect];
  if (!self) {
    return nil;
  }

  _rootView = [DYView new];
  _root = [DYContainer newWithView:_rootView];
  [self addSubview:_rootView];

  return self;
}

- (void)setFrame:(NSRect)frame
{
  [super setFrame:frame];
  _root.size = [DYSize fromCGSize:frame.size];
  [_root setNeedsLayout];
}

- (CGSize)computeSize
{
  return [_root rootSizeComputingIfNecessary];
}

@end
