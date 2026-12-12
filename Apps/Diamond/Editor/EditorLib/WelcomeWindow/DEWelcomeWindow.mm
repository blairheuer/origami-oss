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

#import "DEWelcomeWindow.h"

#import <EditorLib/DEWelcomeWindowManager.h>
#import <Utils/DESafeAccess.h>

@implementation DEWelcomeWindow

+ (void)showWelcomeWindowComponentStore
{
  if (auto manager = DESafeCastToProtocol((NSApp.delegate), DEWelcomeWindowManager)) {
    [manager showWelcomeWindowComponentStore];
  }
}

+ (void)showWelcomeWindowComponentStoreLibraryWithID:(NSString *)libraryID
{
  if (auto manager = DESafeCastToProtocol((NSApp.delegate), DEWelcomeWindowManager)) {
    [manager showWelcomeWindowComponentStoreLibraryWithID:libraryID];
  }
}

+ (instancetype)welcomeWindow
{
  const NSWindowStyleMask styleMask = NSWindowStyleMaskBorderless | NSWindowStyleMaskTitled |
    NSWindowStyleMaskClosable | NSWindowStyleMaskFullSizeContentView | NSWindowStyleMaskResizable;

  DEWelcomeWindow *window = [[DEWelcomeWindow alloc] initWithContentRect:CGRectZero
                                                               styleMask:styleMask
                                                                 backing:NSBackingStoreBuffered
                                                                   defer:NO];

  if (!window) {
    return nil;
  }

  window.movableByWindowBackground = YES;
  window.titlebarAppearsTransparent = YES;
  window.collectionBehavior = NSWindowCollectionBehaviorFullScreenNone;
  window.backgroundColor = [NSColor clearColor];

  return window;
}

- (void)setContentViewController:(NSViewController *)contentViewController
{
  [super setContentViewController:contentViewController];
  self.minSize = contentViewController.view.frame.size;
}

@end
