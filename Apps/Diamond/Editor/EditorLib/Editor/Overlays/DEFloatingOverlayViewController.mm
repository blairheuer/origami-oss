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

#import "DEFloatingOverlayViewController.h"

#import <DEView/DEView.h>

#define DEBUG_OVERLAY 0

@interface DEFloatingOverlayViewController ()
@property (nonatomic, strong) DEView *view;
@end

@implementation DEFloatingOverlayViewController

@dynamic view;

- (void)loadView
{
  self.view = [[DEView alloc] initWithFrame:CGRectZero];
  self.view.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
#if DEBUG_OVERLAY
  self.view.backgroundColor = [[NSColor redColor] colorWithAlphaComponent:0.2];
#else
  self.view.backgroundColor = [NSColor clearColor];
#endif
}

@end
