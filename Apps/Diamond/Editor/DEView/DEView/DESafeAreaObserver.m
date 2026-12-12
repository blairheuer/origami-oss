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

#import "DESafeAreaObserver.h"

NSString *const DEViewSafeAreaInsetsDidChangeNotification = @"DEViewSafeAreaInsetsDidChangeNotification";
NSString *const DEViewSafeAreaInsetsDidChangeInsetsKey = @"insets";

@implementation DESafeAreaObserver {
  void (^_callback)(NSEdgeInsets);
}

- (instancetype)initWithChangedCallback:(void (^)(NSEdgeInsets newSafeAreaInsets))onChanged
{
  self = [super init];
  if (self) {
    _callback = [onChanged copy];
  }
  return self;
}

- (void)setEnabled:(BOOL)enabled
{
  _enabled = enabled;
  if (enabled) {
    // Register for safe area notifications
    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(_updateSafeAreaInsets:)
                                                 name:DEViewSafeAreaInsetsDidChangeNotification
                                               object:nil];
  } else {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
  }
}

- (void)_updateSafeAreaInsets:(NSNotification *)notification
{
  NSValue *const value = notification.userInfo[DEViewSafeAreaInsetsDidChangeInsetsKey];
  if (!value) {
    return;
  }
  NSEdgeInsets insets = value.edgeInsetsValue;
  if (_callback) {
    _callback(insets);
  }
}

@end
