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

#import <AppKit/AppKit.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

// Some information is requested lazily and so this will notify when that occurs
@protocol DEPixelcloudArtboardMetadataDelegate;

typedef void (^DEPixelcloudArtboardImageRequest)(void (^callback)(NSImage *_Nullable image));

/**
 Exposes information about an artboard to the PX uploader
 */
D_FINAL_CLASS
@interface DEPixelcloudArtboard : NSObject
@property (nonatomic, readonly, assign) NSUInteger identifier;
@property (nonatomic, readonly, copy) NSString *title;
@property (nullable, nonatomic, readonly, copy) NSImage *previewImage;
@property (nonatomic, readonly, copy) DEPixelcloudArtboardImageRequest previewImageBlock;

// This will be set automatically and will be overridden if already set!
@property (nullable, nonatomic, weak) id<DEPixelcloudArtboardMetadataDelegate> delegate;

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithIdentifier:(NSUInteger)identifier
                             title:(NSString *)title
                 previewImageBlock:(DEPixelcloudArtboardImageRequest)previewImageBlock NS_DESIGNATED_INITIALIZER;

+ (instancetype)artboardWithIdentifier:(NSUInteger)identifier
                                 title:(NSString *)title
                     previewImageBlock:(DEPixelcloudArtboardImageRequest)previewImageBlock;

@end

@protocol DEPixelcloudArtboardMetadataDelegate <NSObject>
- (void)artboard:(DEPixelcloudArtboard *)artboard didRequestPreviewImage:(NSImage *)image;
@end

NS_ASSUME_NONNULL_END
