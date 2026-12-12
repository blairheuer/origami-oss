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

@protocol DEEditorBannerController;

@protocol DEEditorBannerControllerInterface <NSObject>
/// Call this if the banner needs to resize to fit new content
- (void)invalidateBannerHeight;
- (void)dismissBannerController:(id<DEEditorBannerController>)bannerController;
@end

@protocol DEEditorBannerController <NSObject>
/// Keep a weak reference to this to have an API for the banners
- (void)setBannerInterface:(id<DEEditorBannerControllerInterface>)interface;
/// This can be called as the window resizes to get the best height to fit the banner content
- (CGFloat)bannerHeightForWidth:(CGFloat)width;
@end
