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

#import <EditorRemodel/DEWelcomeWindowComponentModel.h>
#import <EditorRemodel/DEWelcomeWindowTemplateModel.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

typedef void (^DEWelcomeWindowItemTemplateMatchHandler)(DEWelcomeWindowTemplateModel *model);
typedef void (^DEWelcomeWindowItemComponentMatchHandler)(DEWelcomeWindowComponentModel *model);

D_FINAL_CLASS
@interface DEWelcomeWindowItem : NSObject <NSCopying>

+ (instancetype)componentWithModel:(DEWelcomeWindowComponentModel *)model NS_SWIFT_NAME(component(model:));
+ (instancetype)templateWithModel:(DEWelcomeWindowTemplateModel *)model NS_SWIFT_NAME(template(model:));

D_INIT_AND_NEW_UNAVAILABLE

- (void)matchTemplate:(nullable NS_NOESCAPE DEWelcomeWindowItemTemplateMatchHandler)templateMatchHandler
            component:(nullable NS_NOESCAPE DEWelcomeWindowItemComponentMatchHandler)componentMatchHandler
  NS_SWIFT_NAME(match(template:component:));

@end

NS_ASSUME_NONNULL_END
