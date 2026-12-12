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

#import <Foundation/Foundation.h>

#import <DesktopUIUtils/DEWindowControllerBase.h>
#import <EditorLib/DEDocument.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

@class DEConnectionsOverlaySurface;
@class DEDeviceInfo;

// Main window controller for Origami Studio
@interface DEEditorWindowController : DEWindowControllerBase <DEDocumentDelegate>

D_INIT_AND_NEW_UNAVAILABLE

@property (nonatomic, readonly, strong) DEConnectionsOverlaySurface *overlayConnectionsSurface;

- (void)notifySplitViewSizeChanged;
- (nullable DEDeviceInfo *)deviceInfo;

/**
 Called when the first responder will change. This method allows us to optionally specify a different first responder if we want
 */
- (NSResponder *)firstResponderWillChange:(NSResponder *)responder;

@end

NS_ASSUME_NONNULL_END
