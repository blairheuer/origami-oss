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

#include <Common/DPlatformDefines.h>
#include <Utils/DDefines.h>
#include <diamond/foundation/text_attributes.h>

typedef NS_ENUM(NSUInteger, DTTextTransform) {
  DTTextTransformNone,
  DTTextTransformUppercase,
  DTTextTransformLowercase,
  DTTextTransformCapitalize,
};

D_EXTERN NSUnderlineStyle
DTUnderlineStyleFromTextDecorator(diamond::engine::TextDecoratorStyle s);

D_EXTERN NSUnderlineStyle
DTStrikeThroughStyleFromTextDecorator(diamond::engine::TextDecoratorStyle s);

D_EXTERN DTTextTransform
DTTextTransformFromDiamondType(diamond::engine::TextTransformType s);

D_EXTERN diamond::engine::TextTransformType
DiamondTextTransformTypeFromDTTextTransform(DTTextTransform s);

D_EXTERN diamond::engine::TextDecoratorStyle
DTDecoratorStyleFromUnderlineAndStrike(NSUnderlineStyle u, NSUnderlineStyle s);
