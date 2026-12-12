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

#import <Model/DEMainLookup.h>
#import <Utils/DDefines.h>

@class DEComponent;
@class DEComponentAndValues;
@class DEExternalComponent;

NS_ASSUME_NONNULL_BEGIN

/**
 A DEMainLookup that is aware of an ongoing delta in the mains available. Useful in context
 with an ongoing change to the mains, for example, inside an InsertionModel.

 It'll prioritize mains added, changed or deleted and fallback to a baseMainLookup for unchanged
 mains.
 */
@interface DEDeltaMainLookup : NSObject <DEMainLookup>

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithBaseMainLookup:(id<DEMainLookup>)baseMainLookup
                    insertedComponents:(NSDictionary<NSString *, DEComponentAndValues *> *)insertedComponents
                     changedComponents:(NSDictionary<NSString *, DEComponent *> *)changedComponents
             changedExternalComponents:(NSDictionary<NSString *, DEExternalComponent *> *)changedExternalComponents
                     deletedComponents:(NSSet<NSString *> *)deletedComponents NS_DESIGNATED_INITIALIZER;

@end

NS_ASSUME_NONNULL_END
