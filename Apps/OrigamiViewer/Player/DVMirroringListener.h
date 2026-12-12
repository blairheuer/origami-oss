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

NS_ASSUME_NONNULL_BEGIN

@class DVMirroringListener;
@class DVRendererViewController;

NS_SWIFT_UI_ACTOR
@protocol DVMirroringListenerDelegate <NSObject>

/// Origami Studio started mirroring: present `controller` full screen.
- (void)mirroringListener:(DVMirroringListener *)listener
  didStartMirroringWithViewController:(DVRendererViewController *)controller
  NS_SWIFT_NAME(mirroringListener(_:didStartMirroringWith:));

/// Mirroring ended (Studio stopped or the device disconnected): dismiss the controller.
- (void)mirroringListenerDidStopMirroring:(DVMirroringListener *)listener;

/// Studio saved a prototype to this device ("Save to iPhone").
- (void)mirroringListener:(DVMirroringListener *)listener
  didReceivePrototypeAtURL:(NSURL *)url NS_SWIFT_NAME(mirroringListener(_:didReceivePrototypeAt:));

@end

/// Listens for Origami Studio on the peertalk port: over USB through usbmuxd on a device,
/// or on localhost when running in the iOS Simulator.
@interface DVMirroringListener : NSObject

- (instancetype)init NS_UNAVAILABLE;
+ (instancetype)new NS_UNAVAILABLE;

/// Prototypes saved from Studio are written to `directory`.
- (instancetype)initWithPrototypesDirectory:(NSURL *)directory NS_DESIGNATED_INITIALIZER
  NS_SWIFT_NAME(init(prototypesDirectory:));

@property (nonatomic, weak, nullable) id<DVMirroringListenerDelegate> delegate;

@property (nonatomic, readonly) BOOL isMirroring;

- (void)startListening;

@end

NS_ASSUME_NONNULL_END
