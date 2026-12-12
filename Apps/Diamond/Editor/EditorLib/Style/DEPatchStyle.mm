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

#import "DEPatchStyle.h"

#import <DEReportObjC/DEReportObjC.h>
#import <OrigamiStyles/DEColor.h>
#import <DiamondPreferences/DEPreferences.h>

DEPatchColors patchColors(const DEPatchColor color, const BOOL enabled)
{
  const BOOL highContrast = DEPreferences.enablePatchGraphHighContrast;
  switch (color) {
    case DEPatchColorSearchResult:
    case DEPatchColorNormal:
      return {
        .background =
          deColorOr([DEColor backgroundPatchPorts],
                    (highContrast ? [NSColor dePatchNormalBackground] : [NSColor dePatchNormalBackgroundLowContrast])),
        .title = deColorOr([DEColor backgroundPatchProcessor], [NSColor dePatchNormalTitle]),
        .textTruncationShadowColor = [NSColor dePatchColorNormalTextTruncationShadowColor],
        .portCountHandleColor = [NSColor systemGrayColor],
      };
    case DEPatchColorConsumer:
      if (enabled) {
        return {
          .background = deColorOr(
            [DEColor backgroundPatchPorts],
            (highContrast ? [NSColor dePatchConsumerBackground] : [NSColor dePatchConsumerBackgroundLowContrast])),
          .title = deColorOr([DEColor backgroundPatchConsumer], [NSColor dePatchConsumerTitle]),
          .preview = deColorOr([DEColor backgroundPatchConsumer], [NSColor dePatchConsumerPreview]),
          .previewBorder = deColorOr([NSColor separatorColor], [NSColor dePatchConsumerPreview]),
          .textTruncationShadowColor = [NSColor dePatchColorConsumerTextTruncationShadowColor],
          .portCountHandleColor = [NSColor systemBlueColor],
        };
      } else {
        return {
          .background = deColorOr([DEColor backgroundPatchPorts],
                                  (highContrast ? [NSColor dePatchConsumerDisabledBackground]
                                                : [NSColor dePatchConsumerDisabledBackgroundLowContrast])),
          .title = deColorOr([DEColor backgroundPatchConsumerDisabled], [NSColor dePatchConsumerDisabledTitle]),
          .preview = deColorOr([DEColor backgroundPatchConsumerDisabled], [NSColor dePatchConsumerDisabledPreview]),
          .previewBorder = deColorOr([NSColor separatorColor], [NSColor dePatchConsumerDisabledPreview]),
          .textTruncationShadowColor = [NSColor dePatchColorConsumerTextTruncationShadowColor],
          .portCountHandleColor = [NSColor systemBlueColor],
        };
      }
    case DEPatchColorProducer:
      return {
        .background = deColorOr(
          [DEColor backgroundPatchPorts],
          (highContrast ? [NSColor dePatchProducerBackground] : [NSColor dePatchProducerBackgroundLowContrast])),
        .title = deColorOr([DEColor backgroundPatchProducer], [NSColor dePatchProducerTitle]),
        .preview = deColorOr([DEColor backgroundPatchProducer], [NSColor dePatchProducerPreview]),
        .previewBorder = deColorOr([NSColor separatorColor], [NSColor dePatchProducerPreview]),
        .textTruncationShadowColor = [NSColor dePatchColorProducerTextTruncationShadowColor],
        .portCountHandleColor = [NSColor systemPurpleColor],
      };
    case DEPatchColorLoop:
      return {
        .background =
          deColorOr([DEColor backgroundPatchPorts],
                    (highContrast ? [NSColor dePatchLoopBackground] : [NSColor dePatchLoopBackgroundLowContrast])),
        .title = deColorOr([DEColor backgroundPatchLoop], [NSColor dePatchLoopTitle]),
        .textTruncationShadowColor = [NSColor dePatchColorLoopTextTruncationShadowColor],
        .portCountHandleColor = [DEColor iconGreen],
      };
    case DEPatchColorData:
      return {
        .background =
          deColorOr([DEColor backgroundPatchPorts],
                    (highContrast ? [NSColor dePatchDataBackground] : [NSColor dePatchDataBackgroundLowContrast])),
        .title = deColorOr([DEColor backgroundPatchData], [NSColor dePatchDataTitle]),
        .textTruncationShadowColor = [NSColor dePatchColorNormalTextTruncationShadowColor],
        .portCountHandleColor = [NSColor systemOrangeColor],
      };
    case DEPatchColorPatchBuilder:
      return {
        .background = deColorOr(
          [DEColor backgroundPatchPorts],
          (highContrast ? [NSColor dePatchBuilderBackground] : [NSColor dePatchBuilderBackgroundLowContrast])),
        .title = [DEColor backgroundPatchBuilder],
        .textTruncationShadowColor = [NSColor dePatchColorNormalTextTruncationShadowColor],
        .portCountHandleColor = [DEColor backgroundPatchBuilder],
      };
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(DEPatchColor, color);
  }
}

NSColor *selectionOutlineColor(DEPatchColor color, BOOL enabled)
{
  switch (color) {
    case DEPatchColorNormal:
    case DEPatchColorConsumer:
    case DEPatchColorProducer:
    case DEPatchColorLoop:
    case DEPatchColorData:
    case DEPatchColorPatchBuilder:
      return [NSColor fbeSelectionColor];
    case DEPatchColorSearchResult:
      return [NSColor fbeSearchResultFocusColor];
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(DEPatchColor, color);
  }
};
