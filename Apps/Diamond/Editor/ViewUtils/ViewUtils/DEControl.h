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

#import <DEView/DEView.h>
#import <Utils/DDefines.h>
#import <ViewUtils/DEControlEvents.h>
#import <ViewUtils/DEControlState.h>

NS_ASSUME_NONNULL_BEGIN

@interface DEControl : DEView

D_INIT_AND_NEW_UNAVAILABLE

@property (nonatomic, assign) BOOL enabled; // Default: YES

@property (nonatomic, assign) BOOL selected; // Default: NO

@property (nonatomic, assign) BOOL highlighted; // Default: NO

@property (nonatomic, readonly) DEControlState state;

- (void)addTarget:(nullable id)target action:(SEL)action forControlEvents:(DEControlEvents)controlEvents;

- (void)removeTarget:(nullable id)target action:(nullable SEL)action forControlEvents:(DEControlEvents)controlEvents;

- (NSArray<NSString *> *)actionsForTarget:(nullable id)target
                          forControlEvent:(DEControlEvents)controlEvent; // single event

- (void)sendActionsForControlEvent:(DEControlEvents)event; // single event

- (void)enumerateTargetActions:(void (^)(id _Nullable, SEL))block
               forControlEvent:(DEControlEvents)controlEvent; // single event

@end

NS_ASSUME_NONNULL_END
