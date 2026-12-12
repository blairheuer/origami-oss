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

#import "DImageUtilWebP.h"

#import <ImageIO/ImageIO.h>

NS_ASSUME_NONNULL_BEGIN

namespace diamond {
CGImageRef _Nullable webpCreateImage(const uint8_t *const bytes, const size_t length)
{
  // ImageIO decodes WebP on macOS 11 and later.
  CFDataRef data = CFDataCreate(NULL, bytes, static_cast<CFIndex>(length));
  if (data == NULL) {
    return NULL;
  }
  CGImageSourceRef source = CGImageSourceCreateWithData(data, NULL);
  CFRelease(data);
  if (source == NULL) {
    return NULL;
  }
  CGImageRef imageRef = CGImageSourceCreateImageAtIndex(source, 0, NULL);
  CFRelease(source);
  return imageRef;
}
} // namespace diamond

NS_ASSUME_NONNULL_END
