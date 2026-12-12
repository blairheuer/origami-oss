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

#import "DRMouseCursor.h"

#import <Common/DRCursor.h>

@implementation DRMouseCursor

- (void)updateWithMouseCursor:(diamond::engine::MouseCursorType)cursor andImage:(DRImage *)image andSize:(CGSize)size
{
#if !TARGET_OS_IPHONE
  switch (cursor) {
    case diamond::engine::MouseCursorType::UNSPECIFIED:
    default:
      break;
    case diamond::engine::MouseCursorType::NONE:
      [DRCursor hide:[DRCursor viewerTag]];
      break;
    case diamond::engine::MouseCursorType::CUSTOM:
      if (image) {
        [[[DRCursor alloc] initWithImage:[[NSImage alloc] initWithCGImage:image.CGImage size:size]
                                 hotSpot:NSMakePoint(size.width / 2, size.height / 2)] set:[DRCursor viewerTag]];
      }
      break;
    case diamond::engine::MouseCursorType::ARROW:
      [[DRCursor arrowCursor] set:[DRCursor viewerTag]];
      break;
    case diamond::engine::MouseCursorType::I_BEAM:
      [[DRCursor IBeamCursor] set:[DRCursor viewerTag]];
      break;
    case diamond::engine::MouseCursorType::CROSSHAIR:
      [[DRCursor crosshairCursor] set:[DRCursor viewerTag]];
      break;
    case diamond::engine::MouseCursorType::CLOSED_HAND:
      [[DRCursor closedHandCursor] set:[DRCursor viewerTag]];
      break;
    case diamond::engine::MouseCursorType::OPEN_HAND:
      [[DRCursor openHandCursor] set:[DRCursor viewerTag]];
      break;
    case diamond::engine::MouseCursorType::POINTING_HAND:
      [[DRCursor pointingHandCursor] set:[DRCursor viewerTag]];
      break;
    case diamond::engine::MouseCursorType::RESIZE_LEFT:
      [[DRCursor resizeLeftCursor] set:[DRCursor viewerTag]];
      break;
    case diamond::engine::MouseCursorType::RESIZE_RIGHT:
      [[DRCursor resizeRightCursor] set:[DRCursor viewerTag]];
      break;
    case diamond::engine::MouseCursorType::RESIZE_HORIZONTAL:
      [[DRCursor resizeLeftRightCursor] set:[DRCursor viewerTag]];
      break;
    case diamond::engine::MouseCursorType::RESIZE_UP:
      [[DRCursor resizeUpCursor] set:[DRCursor viewerTag]];
      break;
    case diamond::engine::MouseCursorType::RESIZE_DOWN:
      [[DRCursor resizeDownCursor] set:[DRCursor viewerTag]];
      break;
    case diamond::engine::MouseCursorType::RESIZE_VERTICAL:
      [[DRCursor resizeUpDownCursor] set:[DRCursor viewerTag]];
      break;
    case diamond::engine::MouseCursorType::DISAPPEARING_ITEM:
      [[DRCursor disappearingItemCursor] set:[DRCursor viewerTag]];
      break;
    case diamond::engine::MouseCursorType::I_BEAM_VERTICAL:
      [[DRCursor IBeamCursorForVerticalLayout] set:[DRCursor viewerTag]];
      break;
    case diamond::engine::MouseCursorType::NOT_ALLOWED:
      [[DRCursor operationNotAllowedCursor] set:[DRCursor viewerTag]];
      break;
    case diamond::engine::MouseCursorType::DRAG_LINK:
      [[DRCursor dragLinkCursor] set:[DRCursor viewerTag]];
      break;
    case diamond::engine::MouseCursorType::DRAG_COPY:
      [[DRCursor dragCopyCursor] set:[DRCursor viewerTag]];
      break;
    case diamond::engine::MouseCursorType::CONTEXTUAL_MENU:
      [[DRCursor contextualMenuCursor] set:[DRCursor viewerTag]];
      break;
  }
#endif
}

@end
