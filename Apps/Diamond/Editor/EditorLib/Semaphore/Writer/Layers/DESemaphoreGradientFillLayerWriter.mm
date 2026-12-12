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

#import "DESemaphoreGradientFillLayerWriter.h"

#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DESemaphoreConstants.h>
#import <EditorLib/DESemaphoreLayerWriter.h>
#import <EditorLib/DESemaphoreLayerWriter+Private.h>
#import <EditorLib/DESemaphoreWriterState.h>
#import <Model/DECommonPatches.h>

using diamond::engine::GradientColorType;

@implementation DESemaphoreGradientFillLayerWriter

+ (NSArray<NSString *> *)supportedPrototypes
{
  return @[ DEPatchPrototypeGradientFill ];
}

- (NSString *)semaphoreLayerType
{
  return kDESemaphoreLayerTypeRectangle;
}

- (CGSize)frameSize
{
  return self.state.parentSize;
}

- (NSDictionary *)semaphoreFill
{
  NSDictionary *fill = nil;

  const auto &gradient = self.renderLayer.gradient;
  if (gradient.has_value()) {
    const auto &stops = gradient->gradient.gradientStops;
    fill = @{
      kDESemaphoreKeyFillType : kDESemaphoreFillTypeGradient,
      kDESemaphoreKeyGradient : @ {
        kDESemaphoreKeyGradientStartPosition : deSemaphoreWriterPoint(gradient->gradient.getStartPosition()),
        kDESemaphoreKeyGradientEndPosition : deSemaphoreWriterPoint(gradient->gradient.getEndPosition()),
        kDESemaphoreKeyGradientStartColor :
          deSemaphoreWriterColor(!stops.empty() ? stops[0].color : diamond::engine::FloatVec4 {0, 0, 0, 1}),
        kDESemaphoreKeyGradientEndColor : deSemaphoreWriterColor(
          stops.size() > 1 ? stops[stops.size() - 1].color
                           : (!stops.empty() ? stops[0].color : diamond::engine::FloatVec4 {0, 0, 0, 1})),
        kDESemaphoreKeyGradientType : [self _semaphoreGradientType:gradient->gradient.type],
      },
    };
  }
  return fill;
}

- (NSString *)_semaphoreGradientType:(GradientColorType)gradientType
{
  switch (gradientType) {
    case diamond::engine::GradientColorType::LINEAR:
      return kDESemaphoreGradientTypeLinear;
    case diamond::engine::GradientColorType::RADIAL:
      return kDESemaphoreGradientTypeRadial;
    case diamond::engine::GradientColorType::NONE:
    default:
      // we should not expect to get a solid color for the gradient fill
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(GradientColorType, gradientType);
  }
}

@end
