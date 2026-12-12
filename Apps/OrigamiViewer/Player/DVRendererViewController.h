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

#import <UIKit/UIKit.h>

#import <OrigamiPlayer/DVRendererDisplayStyle.h>

NS_ASSUME_NONNULL_BEGIN

@class DRRendererEngineBridge;
@class DVRendererViewController;

NS_SWIFT_UI_ACTOR
@protocol DVRendererViewControllerDelegate <NSObject>

/// The person chose Exit Prototype in the options menu.
- (void)playerViewControllerDidRequestExit:(DVRendererViewController *)controller;

@end

/// Plays an Origami prototype full screen: a local engine for a prototype file,
/// or a remote engine (Origami Studio mirroring over USB or to the iOS Simulator).
/// The options menu (Restart, Change Scale, Share, Exit) opens with the exit gestures
/// chosen in Settings: shaking the device or tapping with several fingers.
@interface DVRendererViewController : UIViewController

- (instancetype)initWithNibName:(nullable NSString *)nibNameOrNil
                         bundle:(nullable NSBundle *)nibBundleOrNil NS_UNAVAILABLE;
- (nullable instancetype)initWithCoder:(NSCoder *)coder NS_UNAVAILABLE;
- (instancetype)init NS_UNAVAILABLE;
+ (instancetype)new NS_UNAVAILABLE;

/// Creates a local engine and opens the `.origami` or `.diamond` prototype at `url`.
- (instancetype)initWithPrototypeAtURL:(NSURL *)url NS_DESIGNATED_INITIALIZER NS_SWIFT_NAME(init(prototypeURL:));

/// Renders for the engine connected through `bridge` (mirroring).
- (instancetype)initWithRemoteEngineBridge:(DRRendererEngineBridge *)bridge
  NS_SWIFT_UNAVAILABLE("Created by DVMirroringListener");

@property (nonatomic, weak, nullable) id<DVRendererViewControllerDelegate> delegate;

/// The prototype file, or nil while mirroring.
@property (nonatomic, readonly, copy, nullable) NSURL *prototypeURL;

@property (nonatomic, readonly) BOOL isMirroring;

@property (nonatomic, readwrite, assign) DVRendererDisplayStyle displayStyle;

/// Stops the renderer and the engine. Call before dismissing.
- (void)closePrototype;

/// Restarts the prototype from its initial state.
- (void)restartPrototype;

/// Opens the options menu (also opened by the exit gestures).
- (void)showOptionsMenu;

@end

NS_ASSUME_NONNULL_END
