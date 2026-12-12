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
#import <DYDesktop/DYView.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

static const CGFloat kDEComponentUnlinkBannerMinimumHeight = 47;

@protocol DEComponentUnlinkBannerViewDelegate <NSObject>

- (void)openUnlinkDialogForExternalComponents;

@end

@interface DEComponentUnlinkBannerView : DYView
D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithDelegate:(id<DEComponentUnlinkBannerViewDelegate>)delegate NS_DESIGNATED_INITIALIZER;
D_INIT_WITH_CODER_AND_FRAME_UNAVAILABLE

@property (nonatomic, readonly, assign) CGFloat calculatedHeight;

@property (nonatomic, readwrite, strong) NSString *libraryName;

- (void)shakeBanner;

@end

NS_ASSUME_NONNULL_END
