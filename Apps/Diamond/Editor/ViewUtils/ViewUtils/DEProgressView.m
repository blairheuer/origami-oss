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

#import "DEProgressView.h"

NS_ASSUME_NONNULL_BEGIN

@implementation DEProgressView {
  NSTextField *_progressTextField;
  NSString *_progressText;
  NSProgressIndicator *_progressIndicator;
  NSButton *_cancelButton;
}

@dynamic progress;
@dynamic message;

+ (NSRect)preferredFrame
{
  return NSMakeRect(0, 0, 386, 100);
}

- (instancetype)init
{
  self = [super initWithFrame:NSZeroRect];
  if (!self) {
    return nil;
  }

  _progressIndicator = [[NSProgressIndicator alloc] initWithFrame:NSMakeRect(20, 68, 346, 18)];
  _progressIndicator.controlTint = NSGraphiteControlTint;
  _progressIndicator.minValue = 0.0;
  _progressIndicator.maxValue = 1.0;
  _progressIndicator.doubleValue = 0.0;
  [self addSubview:_progressIndicator];

  _progressTextField = [[NSTextField alloc] initWithFrame:NSMakeRect(20, 24, 260, 18)];
  _progressTextField.editable = NO;
  _progressTextField.bezeled = NO;
  _progressTextField.drawsBackground = NO;
  _progressTextField.font = [NSFont systemFontOfSize:13.0];
  [self addSubview:_progressTextField];

  _cancelButton = [[NSButton alloc] initWithFrame:NSMakeRect(286, 22, 80, 22)];
  _cancelButton.bezelStyle = NSBezelStyleRounded;
  _cancelButton.title = NSLocalizedString(@"Cancel", "Cancel progress window.");
  _cancelButton.target = self;
  _cancelButton.action = @selector(cancel:);
  [self addSubview:_cancelButton];

  return self;
}

- (void)setMessage:(NSString *)message
{
  _progressTextField.stringValue = message;
}

- (void)setProgress:(CGFloat)progress
{
  if (progress == 1.0) {
    _progressIndicator.indeterminate = YES;
    [_progressIndicator startAnimation:nil];
  } else {
    _progressIndicator.indeterminate = NO;
    _progressIndicator.doubleValue = progress;
  }
}

- (void)cancel:(id)sender
{
  [self.delegate progressViewShouldCancel:self];
}

@end

NS_ASSUME_NONNULL_END
