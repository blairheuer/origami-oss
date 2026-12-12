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

#import <Model/DEValueType.h>

NS_ASSUME_NONNULL_BEGIN

@class DEValue;
@protocol DETemplateRecipeValueResolver;

extern id<DETemplateRecipeValueResolver> _Nullable DETemplateRecipeValueResolverForJSON(id json,
                                                                                        DEValueType expectedValueType);

/**
 Encapsulates functionality of getting a concrete value
 */
@protocol DETemplateRecipeValueResolver <NSObject>
- (nullable instancetype)initWithJSONObject:(id)jsonObject expectedValueType:(DEValueType)valueType;
@property (nonatomic, readonly) DEValue *value;
@end

/**
 Encapsulates functionality of getting a concrete value. This reads value as is from the recipe.
 */
@interface DETemplateRecipeConcreteValueResolver : NSObject <DETemplateRecipeValueResolver>

@end

/**
 Encapsulates functionality of getting a prefernce value and piping it into the specific document property.
 */
@interface DETemplateRecipePreferencesValueResolver : NSObject <DETemplateRecipeValueResolver>

@end

NS_ASSUME_NONNULL_END
