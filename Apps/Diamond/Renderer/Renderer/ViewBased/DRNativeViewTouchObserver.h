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

#import <Common/DPlatformDefines.h>
#import <RendererBase/DRIdentifier.h>
#import <Utils/DDefines.h>
#import <diamond/foundation/touch.h>

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSUInteger, DRNativeViewTouchPhase) {
  DRNativeViewTouchPhaseBegan,
  DRNativeViewTouchPhaseMoved,
  DRNativeViewTouchPhaseEnded,
  DRNativeViewTouchPhaseCancelled,
};

@class DRNativeViewTouchObserver;

@protocol DRNativeViewTouchObserverDelegate <NSObject>

- (void)nativeViewTouchObserver:(DRNativeViewTouchObserver *)observer
                     identifier:(DRIdentifier)identifier
                          point:(CGPoint)point
                          force:(CGFloat)force
                         button:(diamond::engine::MouseButton)button
                          phase:(DRNativeViewTouchPhase)phase;

@end

@interface DRNativeViewTouchObserver : NSObject

D_INIT_AND_NEW_UNAVAILABLE
- (instancetype)initWithView:(DRView *)view NS_DESIGNATED_INITIALIZER;

@property (nonatomic, weak) id<DRNativeViewTouchObserverDelegate> delegate;
@property (nonatomic, readonly, weak) DRView *view;
@property (nonatomic, getter=isEnabled) BOOL enabled;

- (void)observedViewDidMoveToWindow;
- (void)invalidate;

@end

NS_ASSUME_NONNULL_END
