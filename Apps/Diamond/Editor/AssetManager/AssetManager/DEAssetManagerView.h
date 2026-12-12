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

#import <AssetManager/DEAssetManagerDetailsView.h>
#import <DYDesktop/DYContainerView.h>

@class DEResourceInfo;
@class DEResourceUsage;

NS_ASSUME_NONNULL_BEGIN

@protocol DEAssetManagerViewDelegate <NSObject>

- (void)assetManagerViewClickedReplace:(DEResourceInfo *)resource;
- (void)assetManagerViewClickedExport:(NSArray<DEResourceInfo *> *)assets;
- (nullable DEResourceUsage *)resourceUsageForOpaque:(DEIdentifier)opaque;

@end

@interface DEAssetManagerView : DYContainerView

@property (nonatomic, readonly, strong) DEAssetManagerDetailsView *detailsView;

+ (instancetype)new NS_UNAVAILABLE;
- (instancetype)init NS_UNAVAILABLE;
- (instancetype)initWithDelegate:(nullable id<DEAssetManagerViewDelegate>)delegate
                       tableView:(NSView *)tableView
                     detailsView:(NSView *)detailsView NS_DESIGNATED_INITIALIZER;
- (instancetype)initWithFrame:(CGRect)frame NS_UNAVAILABLE;
- (nullable instancetype)initWithCoder:(NSCoder *)coder NS_UNAVAILABLE;
- (void)setTotalDocumentSize:(NSString *)documentSize;
- (void)setTotalNumberOfAssets:(NSString *)numberOfAssets;
- (void)setGraphFileSize:(NSString *)graphFileSize;
- (void)setDocumentName:(NSString *)documentName;
- (void)setSelectedAssets:(NSArray<DEResourceInfo *> *)assets;

@end

NS_ASSUME_NONNULL_END
