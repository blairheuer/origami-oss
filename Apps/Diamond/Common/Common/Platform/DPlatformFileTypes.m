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

#import "DPlatformFileTypes.h"

NS_ASSUME_NONNULL_BEGIN

@implementation DPlatformFileTypes

#define DStaticFileTypeArray(...)                                                                                      \
  static NSArray *types = nil;                                                                                         \
  static dispatch_once_t onceToken;                                                                                    \
  dispatch_once(&onceToken, ^{                                                                                         \
    types = @[ __VA_ARGS__ ];                                                                                          \
  });                                                                                                                  \
  return types;

+ (NSArray<NSString *> *)imageTypes
{
  DStaticFileTypeArray(@"png", @"jpg", @"jpeg", @"psd", @"tiff", @"tif", @"gif", @"webp", @"hdr", @"exr");
}

+ (NSArray<NSString *> *)videoTypes
{
  DStaticFileTypeArray(@"mp4", @"mov");
}

+ (NSArray<NSString *> *)audioTypes
{
  DStaticFileTypeArray(@"mp3", @"aif", @"aiff", @"wav", @"m4a");
}

+ (NSArray<NSString *> *)modelTypes
{
  DStaticFileTypeArray(@"dae", @"usdz");
}

+ (NSArray<NSString *> *)dataTypes
{
  DStaticFileTypeArray(@"json");
}

+ (NSArray<NSString *> *)scriptTypes
{
  DStaticFileTypeArray(@"js");
}

+ (NSArray<NSString *> *)keyframesTypes
{
  DStaticFileTypeArray(@"kf");
}

+ (NSArray<NSString *> *)lottieTypes
{
  DStaticFileTypeArray(@"lottie");
}

@end

NS_ASSUME_NONNULL_END
