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

@protocol DVPlayerMenuDelegate <NSObject>
- (void)playerMenuDidChooseRestart;
- (void)playerMenuDidChooseChangeScale;
- (void)playerMenuDidChooseShare;
- (void)playerMenuDidChooseExit;
@end

/// The prototype options menu (Restart, Change Scale, Share, Exit) and the scale menu.
@interface DVPlayerMenu : NSObject

- (instancetype)init NS_UNAVAILABLE;
+ (instancetype)new NS_UNAVAILABLE;

+ (UIAlertController *)menuWithDelegate:(id<DVPlayerMenuDelegate>)delegate
                            isMirroring:(BOOL)isMirroring
                               canScale:(BOOL)canScale
                               canShare:(BOOL)canShare;

+ (UIAlertController *)scaleMenuWithCurrentStyle:(DVRendererDisplayStyle)currentStyle
                                         handler:(void (^)(DVRendererDisplayStyle style))handler;

+ (NSString *)titleForDisplayStyle:(DVRendererDisplayStyle)style;

@end

NS_ASSUME_NONNULL_END
