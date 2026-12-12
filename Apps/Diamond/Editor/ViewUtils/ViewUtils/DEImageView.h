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
#import <DYDesktop/DYImageView.h>
#import <Utils/DDefines.h>

@class DEResourceInfo;
@protocol DEImageViewDelegate;

NS_ASSUME_NONNULL_BEGIN

@interface DEImageView : DYImageView

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithFrame:(CGRect)frame NS_DESIGNATED_INITIALIZER;
D_INIT_WITH_CODER_UNAVAILABLE

@property (nonatomic, weak) id<DEImageViewDelegate> delegate;

/* If this is showing a video preview then we don't want to accept pasted image data */
@property (nonatomic, assign) BOOL canAcceptImageData;

@property (nonatomic, assign) BOOL userInteractionEnabled;

@property (nonatomic, strong) NSColor *backgroundColor;

@property (nonatomic, assign) BOOL showFocusRingWhenDropTarget;

@end

@protocol DEImageViewDelegate <NSObject>
/* An array of file extensions that this image view is allowed to receive */
- (NSArray *)allowedFileExtensionsForImageView:(DEImageView *)imageView;

/* An array of UTTypes that this image view is allowed to use for pasted data */
- (NSArray *)allowedPastedDataContentTypesForImageView:(DEImageView *)imageView;

- (void)imageViewDidDeleteResource:(DEImageView *)imageView;
- (void)imageView:(DEImageView *)imageView
  updatedResourceWithURL:(NSURL *)url
      sourceResourceInfo:(nullable DEResourceInfo *)sourceResourceInfo;
- (void)imageView:(DEImageView *)imageView
  updatedResourceWithData:(NSData *)data
                   ofType:(NSString *)type
       sourceResourceInfo:(nullable DEResourceInfo *)sourceResourceInfo;
@end

NS_ASSUME_NONNULL_END
