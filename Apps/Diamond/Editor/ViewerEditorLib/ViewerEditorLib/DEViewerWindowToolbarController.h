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

#import <Cocoa/Cocoa.h>

typedef NS_ENUM(NSInteger, DEToolbarRecordingState) {
  DEToolbarNotRecording,
  DEToolbarPreparedForRecording, /* When it's in full screen mode, but not actually recording */
  DEToolbarRecording,
  DEToolbarProcessingRecording, /* Recording has completed but waiting for user input to save or discard */
};

@interface DEViewerWindowToolbarController : NSObject

@property (nonatomic, readonly, strong) NSToolbar *toolbar;

@property (nonatomic, assign) DEToolbarRecordingState recordingState;

@end

@protocol DEViewerWindowToolbarControllerResponder <NSObject>

- (void)viewerRestart:(id)sender;
- (void)viewerBeginRecordScreen:(id)sender;
- (void)viewerEndRecordScreen:(id)sender;

- (void)viewerToggleDeviceFrame:(id)sender;
- (void)viewerToggleDeviceHand:(id)sender;
- (void)viewerFlipDeviceHand:(id)sender;

- (void)viewerEnableInterfaceOrientation:(id)sender;
- (void)viewerRotateDeviceRight:(id)sender;
- (void)viewerRotateDeviceLeft:(id)sender;

- (void)viewerLightAppearance:(id)sender;
- (void)viewerDarkAppearance:(id)sender;

- (void)viewerMinimizeViewer:(id)sender;
- (void)viewerFullscreenViewer:(id)sender;
- (void)viewerToggleOneToOneViewer:(id)sender;

- (void)viewerEnableSoftKeyboard:(id)sender;

- (void)viewerTakeSnapshot:(id)sender;

- (void)viewerToggleSlowAnimations:(id)sender;

- (void)viewerFrontCameraDeviceSelected:(id)sender;
- (void)viewerRearCameraDeviceSelected:(id)sender;

@end
