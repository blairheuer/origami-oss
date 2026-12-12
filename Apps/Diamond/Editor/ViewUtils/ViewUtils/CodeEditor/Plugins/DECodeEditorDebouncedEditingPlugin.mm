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

#import "DECodeEditorDebouncedEditingPlugin.h"

#import <Utils/DESafeAccess.h>
#import <Utils/NSTimer+DEWeakTarget.h>

@implementation DECodeEditorDebouncedEditingPlugin {
  NSTimeInterval _debounceDelay;
  void (^_onEdited)(NSString *edited);
  NSTimer *_debounceTimer;
}

- (instancetype)initWithDebounceDelay:(NSTimeInterval)debounceDelay onEdited:(void (^)(NSString *_Nonnull))onEdited
{
  self = [super init];
  if (!self) {
    return nil;
  }
  _debounceDelay = debounceDelay;
  _onEdited = [onEdited copy];
  return self;
}

#pragma mark - DECodeEditorAddon

- (void)attachToEditorInterface:(id<DECodeEditorPluginInterface>)interface
{
  // no-op
}

- (void)codeEditorTextDidChange:(NSString *)text updateSource:(DECodeEditorUpdateSource)updateSource
{
  // This only notifies of manual text input
  if (updateSource == DECodeEditorUpdateSourceCodePath) {
    return;
  }
  if (_debounceTimer.isValid) {
    [_debounceTimer invalidate];
  }
  _debounceTimer = [NSTimer scheduledTimerWithTimeInterval:_debounceDelay
                                                weakTarget:self
                                                  selector:@selector(debounceTicked:)
                                                  userInfo:text
                                                   repeats:NO];
}

- (void)debounceTicked:(NSTimer *)sender
{
  NSString *const text = sender.userInfo;
  DESafeCallBlock(_onEdited, text);
}

@end
