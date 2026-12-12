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
#import <QuartzCore/QuartzCore.h>

#pragma once

// Will just fallback to using UIImage on iOS, but on OSX we need to expose
// image scale so keep track of it ourselves

#import <diamond/foundation/types.h>

typedef NS_ENUM(NSInteger, DRImageExportError) {
  DRImageFailedToWriteExportError,
  DRImagePathFailedExportError,
};

#if TARGET_OS_IPHONE
#import <UIKit/UIKit.h>
@interface DRImage : UIImage
#else
#import <CoreGraphics/CoreGraphics.h>

NS_ASSUME_NONNULL_BEGIN
@interface DRImage : NSObject

@property (nonatomic, readonly, assign) diamond::engine::Float scale;

@property (nullable, nonatomic, readonly, assign) CGImageRef CGImage;

@property (nonatomic, readonly) CGSize size;

NS_ASSUME_NONNULL_END

#endif
NS_ASSUME_NONNULL_BEGIN

@property (nullable, nonatomic, readonly) CAKeyframeAnimation *animatedImageAnimation;

+ (nullable DRImage *)imageWithCGImage:(CGImageRef)image scale:(diamond::engine::Float)scale;

- (BOOL)saveToURL:(NSURL *)fileURL error:(NSError *_Nullable *_Nullable)error;

- (void)unpackAnimatedImagesIfNeeded:(nullable NSData *)animatedImageData;

- (nullable NSData *)dataRepresentation;

@end
NS_ASSUME_NONNULL_END
