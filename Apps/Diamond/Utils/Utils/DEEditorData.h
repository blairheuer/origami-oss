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

#pragma once

#import <CoreGraphics/CoreGraphics.h>
#import <Foundation/Foundation.h>

#import <Utils/DDefines.h>
#import <Utils/DSetterDefines.h>

#if TARGET_OS_IPHONE
#import <UIKit/UIKit.h>
#define DEdgeInsets UIEdgeInsets
#else
#define DEdgeInsets NSEdgeInsets
#endif

D_EXTERN NSArray<NSNumber *> *DEJSONArrayFromPoint(CGPoint pt);

D_EXTERN CGPoint DEPointFromJSONArray(NSArray<NSNumber *> *a);

D_EXTERN NSArray<NSNumber *> *DEJSONArrayFromSize(CGSize sz);

D_EXTERN CGSize DESizeFromJSONArray(NSArray<NSNumber *> *a);

D_EXTERN NSArray<NSNumber *> *DEJSONArrayFromEdgeInsets(DEdgeInsets insets);

D_EXTERN DEdgeInsets DEEdgeInsetsFromJSONArray(NSArray<NSNumber *> *a);
