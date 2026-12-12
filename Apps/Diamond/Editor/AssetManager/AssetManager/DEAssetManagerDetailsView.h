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

#import <AssetManager/DEAssetManagerImageFetcher.h>
#import <AssetManager/DEResourceUsage+Mutations.h>
#import <DYDesktop/DYContainerView.h>
#import <Model/DEResourceInfo.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

@interface DEAssetManagerDetailsView : DYContainerView <DYAutoSizableView>

D_INIT_AND_NEW_UNAVAILABLE
- (instancetype)initWithFrame:(NSRect)frameRect NS_DESIGNATED_INITIALIZER;
D_INIT_WITH_CODER_UNAVAILABLE

- (void)setDetailsForAssets:(NSArray<DEResourceInfo *> *)assets
          usingImageFetcher:(DEAssetManagerImageFetcher *)imgFetcher
         usingResourceUsage:(nullable DEResourceUsage *)usage;
@end

NS_ASSUME_NONNULL_END
