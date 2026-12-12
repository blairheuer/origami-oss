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
#import <DYDesktop/DYContainerView.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

@class DEComponent;
@class DRImage;

@protocol DEComponentPublishingDetailsViewDelegate;

/**
 This view is used to set details for components during publishing
*/
@interface DEComponentPublishingDetailsView : DYContainerView <DYAutoSizableView>

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithDelegate:(id<DEComponentPublishingDetailsViewDelegate>)delegate NS_DESIGNATED_INITIALIZER;
D_INIT_WITH_CODER_AND_FRAME_UNAVAILABLE
- (void)setItem:(DEComponent *)item;
- (void)setDRImage:(nullable DRImage *)image;
- (void)setNSImage:(nullable NSImage *)image;

- (void)clearFocus;

@end

@protocol DEComponentPublishingDetailsViewDelegate <NSObject>

- (void)componentPublishingDetailsView:(DEComponentPublishingDetailsView *)detailsView
                        didSetPlatform:(NSString *)platform
                               forItem:(DEComponent *)item;

- (void)componentPublishingDetailsView:(DEComponentPublishingDetailsView *)detailsView
                        didSetCategory:(NSString *)category
                               forItem:(DEComponent *)item;

- (void)componentPublishingDetailsView:(DEComponentPublishingDetailsView *)detailsView
                        didSetKeywords:(NSArray<NSString *> *)keywords
                               forItem:(DEComponent *)item;

- (void)componentPublishingDetailsView:(DEComponentPublishingDetailsView *)detailsView
                     didSetDescription:(NSString *)description
                               forItem:(DEComponent *)item;

@end

NS_ASSUME_NONNULL_END
