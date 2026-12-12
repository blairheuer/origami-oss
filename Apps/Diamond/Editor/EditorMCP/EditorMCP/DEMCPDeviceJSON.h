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

@class DEDeviceInfo;

NS_ASSUME_NONNULL_BEGIN

/// A device as editor_state and set_device show it: `name` (as the device picker lists it), `key` (what set_device also
/// takes), `type`, `platform`, the screen `size` in points as the Viewer shows it now, `scale`, and the device `color` when it
/// comes in more than one (`colors` lists them), shown as the device picker checks it.
FOUNDATION_EXPORT NSDictionary<NSString *, id> *DEMCPDeviceJSON(DEDeviceInfo *device, NSString *_Nullable color);

NS_ASSUME_NONNULL_END
