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

#import <map>

#import <Foundation/Foundation.h>

@class DEPortModel;

namespace diamond::inspector {
BOOL color(DEPortModel *port);

BOOL cornerRadius(DEPortModel *port);

BOOL json(DEPortModel *port);

BOOL font(DEPortModel *port);

BOOL anchor(DEPortModel *anchor);

BOOL pivot(DEPortModel *anchor);

BOOL vector(DEPortModel *port);

BOOL sound(DEPortModel *port);

BOOL media(DEPortModel *port);

BOOL pulse(DEPortModel *port);

BOOL checkbox(DEPortModel *port);

BOOL enableLayout(DEPortModel *port);

BOOL supportsSegmentedControl(DEPortModel *port);

BOOL enumeration(DEPortModel *port);

BOOL segmentedEnumeration(DEPortModel *port);

BOOL layerID(DEPortModel *port);

BOOL path(DEPortModel *port);

BOOL designSystem(DEPortModel *port);

BOOL textStyle(DEPortModel *port);

BOOL colorStyle(DEPortModel *port);

BOOL textAttributes(DEPortModel *port);

BOOL percent(DEPortModel *port);

BOOL duration(DEPortModel *port);

BOOL number(DEPortModel *port);

BOOL text(DEPortModel *port);

BOOL positionType(DEPortModel *port);

BOOL dimension(DEPortModel *port);

BOOL size(DEPortModel *port);

BOOL spacing(DEPortModel *port);

BOOL spacingVec2(DEPortModel *port);

BOOL keyframesFile(DEPortModel *port);

BOOL model3DFile(DEPortModel *port);

BOOL layerEffects(DEPortModel *port);

BOOL lottieAnimation(DEPortModel *port);

BOOL connection(DEPortModel *port);

BOOL rawData(DEPortModel *port);

using Predicate = BOOL (*)(DEPortModel *);
} // namespace diamond::inspector
