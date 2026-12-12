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

#import "DEPatchUpgradeReviewViewController.h"

@implementation DEPatchUpgradeReviewViewController {
  __weak id<DEPatchUpgradeReviewViewControllerDelegate> _delegate;

  DEEditorStatusHostView *_editorStatus;
  NSEvent *_eventMonitor;
}

- (instancetype)initWithDelegate:(id<DEPatchUpgradeReviewViewControllerDelegate>)delegate
{
  self = [super initWithNibName:nil bundle:nil];
  if (!self) {
    return nil;
  }

  _delegate = delegate;

  return self;
}

- (void)present:(NSUInteger)upgradeCount
{
  NSString *labelText;
  if (upgradeCount == 1) {
    labelText =
      NSLocalizedString(@"1 Component Updated", @"Notification when a single component has finished updating");
  } else {
    labelText =
      [NSString stringWithFormat:NSLocalizedString(@"%lu Components Updated",
                                                   @"Notification when multiple component has finished updating"),
                                 (unsigned long)upgradeCount];
  }

  _editorStatus = [DEEditorStatusHostView newActionWithMessage:labelText actionLabel:@"Undo"];
  [_delegate showUpgradeEditorStatus:_editorStatus];
  _editorStatus.nextResponder = self;

  // monitor events so we can close the editor status if clicked outside of it
  _eventMonitor = [NSEvent
    addLocalMonitorForEventsMatchingMask:(NSEventMaskLeftMouseDown)
                                 handler:^(NSEvent *event) {
                                   NSPoint localPointToScreen =
                                     [event.window convertPointToScreen:event.locationInWindow];
                                   NSRect pointInWindow = [self->_editorStatus convertRect:self->_editorStatus.bounds
                                                                                    toView:nil];
                                   NSRect editorStatusRect =
                                     [self->_editorStatus.window convertRectToScreen:pointInWindow];
                                   if (!NSPointInRect(localPointToScreen, editorStatusRect)) {
                                     [self dismissEditorStatus];
                                   }
                                   return event;
                                 }];
}

- (void)dismissEditorStatus
{
  if (_editorStatus != nil) {
    [_delegate closeUpgradeEditorStatus:_editorStatus];

    // stop monitoring click events once the status is closed
    if (_eventMonitor != nil) {
      [NSEvent removeMonitor:_eventMonitor];
      _eventMonitor = nil;
    }
    _editorStatus = nil;
  }
}

#pragma mark - DEEditorStatusResponder

- (void)editorStatusDidClickEmptySpace:(DEEditorStatusHostView *)editorStatus
{
}

- (void)editorStatusDidClickButton:(DEEditorStatusHostView *)editorStatus
{
  [_delegate upgradeReviewPressedRevertChanges];
}

@end
