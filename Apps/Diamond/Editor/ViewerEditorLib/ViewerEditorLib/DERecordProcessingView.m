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

#import "DERecordProcessingView.h"

@implementation DERecordProcessingView {
  NSProgressIndicator *_progressIndicator;
}

- (instancetype)initWithFrame:(NSRect)frameRect
{
  self = [super initWithFrame:frameRect];
  if (!self) {
    return nil;
  }

  self.wantsLayer = YES;
  self.layer.backgroundColor = [[NSColor grayColor] colorWithAlphaComponent:0.6].CGColor;

  _progressIndicator = [[NSProgressIndicator alloc] initWithFrame:NSZeroRect];
  _progressIndicator.style = NSProgressIndicatorStyleSpinning;
  _progressIndicator.indeterminate = YES;
  [_progressIndicator startAnimation:nil];
  [self addSubview:_progressIndicator positioned:NSWindowAbove relativeTo:nil];

  return self;
}

- (void)layout
{
  [super layout];

  // Position spinner in middle of screen.
  const NSSize progressIndicatorSize = NSMakeSize(60., 60.);
  const NSRect bounds = self.bounds;
  _progressIndicator.frame = (NSRect) {
    .origin =
      {
        .x = floor((bounds.size.width - progressIndicatorSize.width) / 2.),
        .y = floor((bounds.size.height - progressIndicatorSize.height) / 2.),
      },
    .size = progressIndicatorSize,
  };
}

@end
