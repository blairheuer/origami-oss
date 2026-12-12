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

#import <Model/DIdentifierMutableDictionary.h>
#import <Utils/DDefines.h>

@class DEComponentAndValues;
@class DEComposition;
@class DEResourceInfo;
@class DEValue;

NS_ASSUME_NONNULL_BEGIN

D_FINAL_CLASS
@interface DESystemMakerCompositionBundle : NSObject <NSCopying>

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithComposition:(DEComposition *)composition
                         rootValues:(DIdentifierDictionary<DEValue *> *)rootValues
                      rootResources:(DIdentifierDictionary<DEResourceInfo *> *)rootResources
              allDocumentComponents:(NSDictionary<NSString *, DEComponentAndValues *> *)allDocumentComponents
  NS_DESIGNATED_INITIALIZER;

@property (nonatomic, readonly, copy) DEComposition *composition;
@property (nonatomic, readonly, copy) DIdentifierDictionary<DEValue *> *rootValues;
@property (nonatomic, readonly, copy) DIdentifierDictionary<DEResourceInfo *> *rootResources;
@property (nonatomic, readonly, copy)
  NSDictionary<NSString *, DEComponentAndValues *> *allDocumentComponentsOfTheComposition;

@end

NS_ASSUME_NONNULL_END
