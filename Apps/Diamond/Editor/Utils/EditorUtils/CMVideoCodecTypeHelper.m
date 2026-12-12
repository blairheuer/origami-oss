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

#import "CMVideoCodecTypeHelper.h"

#import <CoreMedia/CoreMedia.h>

@implementation CMVideoCodecTypeHelper

+ (NSDictionary<NSNumber *, NSString *> *)CMVideoCodecTypeToStringMap
{
  static NSDictionary<NSNumber *, NSString *> *map = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    map = @{
      @(kCMVideoCodecType_Animation) : @"Animation",
      @(kCMVideoCodecType_Cinepak) : @"Cinepak",
      @(kCMVideoCodecType_JPEG) : @"JPEG",
      @(kCMVideoCodecType_JPEG_OpenDML) : @"JPEG OpenDML",
      @(kCMVideoCodecType_SorensonVideo) : @"Sorenson Video",
      @(kCMVideoCodecType_SorensonVideo3) : @"SVQ3",
      @(kCMVideoCodecType_H263) : @"H.263",
      @(kCMVideoCodecType_H264) : @"H.264",
      @(kCMVideoCodecType_HEVC) : @"HEVC",
      @(kCMVideoCodecType_HEVCWithAlpha) : @"HEVC With Alpha",
      @(kCMVideoCodecType_DolbyVisionHEVC) : @"Dolby Vision HEVC",
      @(kCMVideoCodecType_MPEG4Video) : @"MPEG4 Video",
      @(kCMVideoCodecType_MPEG2Video) : @"MPEG2 Video",
      @(kCMVideoCodecType_MPEG1Video) : @"MPEG1 Video",
      @(kCMVideoCodecType_VP9) : @"VP9",

      @(kCMVideoCodecType_DVCNTSC) : @"DVC NTSC",
      @(kCMVideoCodecType_DVCPAL) : @"DVC PAL",
      @(kCMVideoCodecType_DVCProPAL) : @"DVC ProPal",
      @(kCMVideoCodecType_DVCPro50NTSC) : @"DVC Pro50 NTSC",
      @(kCMVideoCodecType_DVCPro50PAL) : @"DVC Pro50 PAL",
      @(kCMVideoCodecType_DVCPROHD720p60) : @"DVC ProHD 720p60",
      @(kCMVideoCodecType_DVCPROHD720p50) : @"DVC ProHD 720p50",
      @(kCMVideoCodecType_DVCPROHD1080i60) : @"DVC ProHD 1080i60",
      @(kCMVideoCodecType_DVCPROHD1080i50) : @"DVC ProHD 1080i50",
      @(kCMVideoCodecType_DVCPROHD1080p30) : @"DVC ProHD 1080p30",
      @(kCMVideoCodecType_DVCPROHD1080p25) : @"DVC PROHD 1080p25",

      @(kCMVideoCodecType_AppleProRes4444XQ) : @"Apple ProRes 4444 XQ",
      @(kCMVideoCodecType_AppleProRes4444) : @"Apple ProRes 4444",
      @(kCMVideoCodecType_AppleProRes422HQ) : @"Apple ProRes 422 HQ",
      @(kCMVideoCodecType_AppleProRes422) : @"Apple ProRes 422",
      @(kCMVideoCodecType_AppleProRes422LT) : @"Apple ProRes 422 LT",
      @(kCMVideoCodecType_AppleProRes422Proxy) : @"Apple ProRes 422 Proxy",
      @(kCMVideoCodecType_AppleProResRAW) : @"Apple ProRes RAW)",
      @(kCMVideoCodecType_AppleProResRAWHQ) : @"Apple ProRes RAWHQ",

      @(kCMVideoCodecType_DisparityHEVC) : @"Disparity HEVC",
      @(kCMVideoCodecType_DepthHEVC) : @"Depth HEVC",
    };
  });
  return map;
}

+ (nullable NSString *)stringFromCodec:(CMVideoCodecType)codecType
{
  NSString *text = self.CMVideoCodecTypeToStringMap[@(codecType)];
  return text;
}

@end
