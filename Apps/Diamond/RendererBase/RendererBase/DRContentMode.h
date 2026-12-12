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

#import <CoreGraphics/CGGeometry.h>
#import <CoreGraphics/CoreGraphics.h>
#import <Foundation/Foundation.h>

#import <diamond/foundation/render_layer.h>

NSString *DRContentModeToContentsGravity(diamond::engine::ContentMode contentMode);

NSString *DRContentModeToVideoGravity(diamond::engine::ContentMode contentMode);

CGRect DRAspectFitRectFromSize(CGSize naturalSize, CGSize targetSize);

CGRect DRRectFromSizeWithContentMode(CGSize naturalSize, CGSize targetSize, diamond::engine::ContentMode contentMode);
