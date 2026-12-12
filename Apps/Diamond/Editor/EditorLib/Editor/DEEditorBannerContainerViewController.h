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
#import <EditorLib/DEEditorBannerController.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

@protocol DEEditorBannerContainerViewControllerDelegate;

/**
 This can host banner controllers to show content persistent at the top of the editor.
 */
@interface DEEditorBannerContainerViewController : NSViewController

D_INIT_WITH_CODER_UNAVAILABLE
D_INIT_WITH_NIB_NAME_UNAVAILABLE

- (instancetype)init NS_DESIGNATED_INITIALIZER;

@property (nullable, nonatomic, weak) id<DEEditorBannerContainerViewControllerDelegate> delegate;
@property (nonatomic, assign) CGFloat calculatedBannerHeight;

- (void)registerBannerViewController:(NSViewController<DEEditorBannerController> *)bannerVC;

- (void)setBannerVisible:(BOOL)visible forController:(NSViewController<DEEditorBannerController> *)bannerVC;

@end

@protocol DEEditorBannerContainerViewControllerDelegate <NSObject>
- (void)bannerDidCalculateHeight:(CGFloat)height;
@end

NS_ASSUME_NONNULL_END
