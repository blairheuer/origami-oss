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

#import "DERecordSourceConfig.h"

#import <DEReportObjC/DEReportObjC.h>

NSString *DERecordSourceToAnalyticsString(DERecordSource source)
{
  NSString *result = nil;

  switch (source) {
    case DERecordSourceFullScreen:
      result = @"fullScreen";
      break;

    case DERecordSourceScreenOnly:
      result = @"deviceScreenOnly";
      break;

    case DERecordSourceDeviceAndScreen:
      result = @"deviceAndScreen";
      break;
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT(DERecordSource, source);
      break;
  }
  return result;
}

AVVideoCodecType DERecordCodecToAVCodecType(DERecordCodec codec)
{
  switch (codec) {
    case DERecordCodecH264:
      return AVVideoCodecTypeH264;
    case DERecordCodecH265:
      return AVVideoCodecTypeHEVC;
    case DERecordCodecPhotoJPEG:
      return AVVideoCodecTypeJPEG;
    case DERecordCodecProRes4444:
      return AVVideoCodecTypeAppleProRes4444;
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(DERecordCodec, codec);
  }
}

AVCaptureSessionPreset DERecordingQualityToAVSessionPreset(DERecordingQuality quality)
{
  switch (quality) {
    case DERecordingQualityHigh:
      return AVCaptureSessionPresetHigh;
    case DERecordingQualityMedium:
      return AVCaptureSessionPresetMedium;
    case DERecordingQualityLow:
      return AVCaptureSessionPresetLow;
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(DERecordingQuality, quality);
  }
}
