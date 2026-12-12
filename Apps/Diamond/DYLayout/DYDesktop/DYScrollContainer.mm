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

#import "DYScrollContainer.h"

#import <DEReportObjC/DEReportObjC.h>
#import <DYLayout/DYLayout.h>

@interface DYNode (Protected)
- (NSView *)managedView;
@property (nonatomic, assign) BOOL isScrollableContainer;
@end

@implementation DYScrollContainer

- (instancetype)initWithScrollView:(__kindof NSScrollView *)scrollView content:(__kindof DYContainer *)content
{
  // This cast is safe.
  self = [super initWithView:(id<DYViewProtocol>)scrollView];
  if (!self) {
    return nil;
  }

  scrollView.documentView = content.managedView;
  _scrollView = scrollView;
  _content = content;

  content.parent = self;
  content.isScrollableContainer = YES;

  return self;
}

- (instancetype)initWithContent:(__kindof DYContainer *)content
{
  return [self initWithScrollView:[NSScrollView new] content:content];
}

+ (instancetype)newWithCustomScrollView:(__kindof NSScrollView *)scrollView withContent:(__kindof DYContainer *)content
{
  return [[self.class alloc] initWithContent:content];
}

+ (instancetype)newWithContent:(__kindof DYContainer *)content
{
  return [[self.class alloc] initWithContent:content];
}

- (NSArray<DYNode __kindof *> *)children
{
  return @[ _content ];
}

- (void)addChild:(__kindof DYNode *)child
{
  DEReportMustFix(
    @"Don't add children directly to the scroll, add them instead to the content passed on the initializer");
}

+ (CGFloat)scrollIndicatorWidth
{
  return 16.;
}

- (CGSize)contentComputedSize
{
  return _content.computedFrame.size;
}

@end
