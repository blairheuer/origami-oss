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

#import <DYDesktop/DYContainerView.h>
#import <Utils/DDefines.h>

@class DETypeInfo;
@class DEValue;
@class DEValueFormatter;

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSUInteger, DEMinMaxFieldType) {
  DEMinMaxFieldTypeMin,
  DEMinMaxFieldTypeMax,
};

/**
 This view shows an inspector field for a given type as well as a reset button
 allowing the value to be reset to nil. This is used for min/max fields so they can be cleared out
 */
@interface DEComponentPopoverMinMaxFormField : DYContainerView

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithFieldType:(DEMinMaxFieldType)fieldType
                         typeInfo:(DETypeInfo *)typeInfo
                   valueFormatter:(nullable DEValueFormatter *)valueFormatter
                         onChange:(void (^)(DEValue *_Nullable /* Value can be nil if reset! */ value))onChange
  NS_DESIGNATED_INITIALIZER;
D_INIT_WITH_CODER_AND_FRAME_UNAVAILABLE

@end

NS_ASSUME_NONNULL_END
