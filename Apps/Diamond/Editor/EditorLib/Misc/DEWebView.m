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

#import "DEWebView.h"

#import <EditorLib/DEWebNavigationDelegateProxy.h>
#import <PixelcloudCore/DEPixelcloud.h>
#import <PixelcloudCore/DEPixelcloudProvider.h>

@implementation DEWebView {
  BOOL _hasSetupCustomLogic;
  BOOL _didDrag;

  DEWebNavigationDelegateProxy *_navigationDelegateProxy;
}

// NOTE: Not all initializers seem to call down to -init, so override all of them.
- (instancetype)initWithCoder:(NSCoder *)coder
{
  self = [super initWithCoder:coder];
  if (self) {
    [self _setupCustomLogic];
  }
  return self;
}

- (instancetype)initWithFrame:(CGRect)frame configuration:(WKWebViewConfiguration *)configuration
{
  _setupCustomHandlersForConfiguration(configuration);
  self = [super initWithFrame:frame configuration:configuration];
  if (self) {
    [self _setupCustomLogic];
  }
  return self;
}

NS_INLINE void _setupCustomHandlersForConfiguration(WKWebViewConfiguration *configuration)
{
  // For some reason, these have to be set before we instantiate with our configuration
  // The docs don't really seem to mention this, but it's the only way I got it to work
  // Register to handle px://SHORTCODE urls
  [DEPixelcloud.provider registerURLSchemeHandlerWithConfiguration:configuration];
}

- (void)_setupCustomLogic
{
  // Avoid being called multiple times depending on how init works here.
  if (_hasSetupCustomLogic) {
    return;
  }
  _hasSetupCustomLogic = YES;

  // Initialize navigation delegate so that our proxy will be setup.
  self.navigationDelegate = nil;

#if DEBUG
  // Show developer tools in debug mode
  [self.configuration.preferences setValue:@YES forKey:@"developerExtrasEnabled"];
#endif
}

#pragma mark - Draggable

- (BOOL)mouseDownCanMoveWindow
{
  return _draggable;
}

- (void)mouseDown:(NSEvent *)event
{
  [super mouseDown:event];
  if (_draggable) {
    _didDrag = NO;
  }
}

- (void)mouseDragged:(NSEvent *)event
{
  [super mouseDragged:event];
  if (_draggable) {
    _didDrag = YES;
  }
}

- (void)mouseUp:(NSEvent *)event
{
  if (_draggable && _didDrag) {
    // we just finished dragging window by the HTML content,
    // don't propagate mouseUp:
    _didDrag = NO;
  } else {
    [super mouseUp:event];
  }
}

#pragma mark - WKNavigationDelegate

- (void)setNavigationDelegate:(id<WKNavigationDelegate>)navigationDelegate
{
  _navigationDelegateProxy = [DEWebNavigationDelegateProxy newWithDelegate:navigationDelegate];
  super.navigationDelegate = _navigationDelegateProxy;
}

@end
