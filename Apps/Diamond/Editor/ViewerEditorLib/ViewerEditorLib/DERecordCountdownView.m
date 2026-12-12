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

#import "DERecordCountdownView.h"

#import <AVFoundation/AVFoundation.h>

#import <OrigamiStyles/NSFont+DEFonts.h>
#import <Utils/NSTimer+DEWeakTarget.h>

@implementation DERecordCountdownView {
  NSTimer *_timer;
  NSArray<NSTextField *> *_countdownNumbers;

  NSUInteger _secondsLeft;
  NSTimer *_countdownTimer;
  BOOL _sessionReady;
}

- (instancetype)initWithFrame:(NSRect)frameRect
{
  self = [super initWithFrame:frameRect];
  if (!self) {
    return nil;
  }

  NSMutableArray *countdownNumbers = [NSMutableArray arrayWithCapacity:3];
  CGFloat x = 194;
  for (NSInteger countdownNumber = 1; countdownNumber <= 3; countdownNumber++) {
    NSTextField *number = [[NSTextField alloc] initWithFrame:NSMakeRect(x, 82, 68, 80)];
    number.alignment = NSTextAlignmentCenter;
    number.editable = NO;
    number.bezeled = NO;
    number.drawsBackground = NO;
    number.font = [NSFont fbeRecordingCountdownNumberFont];
    number.textColor = [NSColor whiteColor];
    number.stringValue = [NSString stringWithFormat:@"%ld", (long)countdownNumber];
    [countdownNumbers addObject:number];
    [self addSubview:number];

    x -= 68;
  }
  _countdownNumbers = [countdownNumbers copy];

  NSTextField *message = [[NSTextField alloc] initWithFrame:NSMakeRect(24, 226, 300, 40)];
  message.editable = NO;
  message.bezeled = NO;
  message.drawsBackground = NO;
  message.font = [NSFont fbeRecordingCountdownMessageFont];
  message.textColor = [NSColor whiteColor];
  message.stringValue =
    NSLocalizedString(@"To end recording, hit", @"Prompt before message to hit Command+Period to end recording.");
  [self addSubview:message];

  NSView *commandKey = [self keyboardKeyViewWithCharacter:@"\u2318"];
  [commandKey setFrameOrigin:CGPointMake(229, 227)];
  [self addSubview:commandKey];

  NSView *periodKey = [self keyboardKeyViewWithCharacter:@"."];
  [periodKey setFrameOrigin:CGPointMake(261, 227)];
  [self addSubview:periodKey];

  _sessionReady = NO;

  [self startCountdown];

  return self;
}

- (void)preloadFinished
{
  _sessionReady = YES;
  // If the timer has already been invalidated, it means the session took longer than the countdown, so we need to tell the delegate in here that we're done.
  if (nil == _countdownTimer) {
    [self.delegate recordCountdownViewDidEnd:self];
  }
}

- (NSView *)keyboardKeyViewWithCharacter:(NSString *)character
{
  NSTextField *key = [[NSTextField alloc] initWithFrame:NSMakeRect(0, 0, 28, 28)];
  key.editable = NO;
  key.bezeled = NO;

  key.wantsLayer = YES;
  key.layer.cornerRadius = 2;
  key.backgroundColor = [NSColor whiteColor];

  key.font = [NSFont fbeRecordingCountdownKeyFont];
  key.textColor = [NSColor blackColor];
  key.alignment = NSTextAlignmentCenter;
  key.stringValue = character;

  return key;
}

- (BOOL)isFlipped
{
  return YES;
}

- (void)mouseDown:(NSEvent *)theEvent
{
  [self completeCountdown];
}

- (void)startCountdown
{
  _secondsLeft = 3;
  [self updateCountdownNumbers];
  _countdownTimer = [NSTimer scheduledTimerWithTimeInterval:1.0
                                                 weakTarget:self
                                                   selector:@selector(updateCountdown:)
                                                   userInfo:nil
                                                    repeats:YES];
}

- (void)completeCountdown
{
  [_countdownTimer invalidate];
  _countdownTimer = nil;
  // If session is not ready after the 3s countdown, we wait a bit longer, so we keep displaying the "1" until we have the session ready.
  if (_sessionReady) {
    [self.delegate recordCountdownViewDidEnd:self];
  }
}

- (void)updateCountdown:(NSTimer *)timer
{
  _secondsLeft--;

  if (_secondsLeft == 0) {
    [self completeCountdown];
  } else {
    [self updateCountdownNumbers];
  }
}

- (void)updateCountdownNumbers
{
  [_countdownNumbers enumerateObjectsUsingBlock:^(NSTextField *number, NSUInteger idx, BOOL *stop) {
    if (self->_secondsLeft == idx + 1) {
      number.textColor = [NSColor whiteColor];
    } else {
      number.textColor = [NSColor colorWithWhite:123. / 255. alpha:1];
    }
  }];
}

@end
