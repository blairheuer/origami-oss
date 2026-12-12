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

#import <Model/DEIdentifier.h>

@interface DESystemMakerComponentModel : NSObject

// Document URL will usually be the maker doc URL. This is used as a key to lookup the patch later for export without relying on identifier or prototypes
+ (instancetype)modelWithIdentifier:(DEIdentifier)identifier
                               name:(NSString *)name
                        documentURL:(NSURL *)URL
                   shouldBeExported:(BOOL)exported;

+ (instancetype)modelWithRepresentation:(NSDictionary *)representation;

- (NSDictionary *)dictionaryRepresentation;

@property (nonatomic, readonly, assign) DEIdentifier identifier;
@property (nonatomic, readonly, assign) BOOL shouldBeExported;
@property (nonatomic, readonly, copy) NSURL *documentURL;
@property (nonatomic, readonly, copy) NSString *name;
@property (nonatomic, readonly, copy) NSURL *typeKitJSON;
@property (nonatomic, readonly, copy) NSURL *colorKitJSON;

@end
