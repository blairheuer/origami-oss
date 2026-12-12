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

#include <Common/DPlatformDefines.h>
#include <Utils/DDefines.h>

// The default line height for a font at a given size can vary based on the
// platform, which means that if we have a text layer sized to fit that is just
// right on one platform, it may clip on another. Thus, we have to have the
// default line height specified so that it is consistent across platforms. We
// cannot programmatically determine what the line height would be on iOS when
// on macOS, so we do the following: (1) precompute the line heights for normal
// font sizes for common fonts and put them in a lookup table and (2) use a
// reasonable default multiple of font size for all other fonts.

D_EXTERN CGFloat
DTFontLineHeight(NSString* fontName, CGFloat size, NSString* platformName);

#if DEBUG
D_EXTERN void DTFontLineHeightComputeLookupTable(
    NSString* fontName,
    NSString* platformName);
#endif
