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

#import <AppKit/AppKit.h>

NS_ASSUME_NONNULL_BEGIN

/**
 Gives every registered document a short session identifier (e.g. "k7q2m") so a client can refer to it. A session
 identifier lives as long as the document is registered and is never reused by the registry, so a document that is
 registered again gets a new one. It is unrelated to the identifier stored in the file's metadata. Main thread only.
 */
@interface DEDocumentRegistry : NSObject

/// The generator is called until it returns an identifier that has not been issued yet.
- (instancetype)initWithSessionIdentifierGenerator:(NSString * (^)(void))generator NS_DESIGNATED_INITIALIZER;

/// Uses randomSessionIdentifier as the generator.
- (instancetype)init;

/// 5 random lowercase characters and digits, leaving out the ones that are easy to confuse (0, 1, i, l, o).
+ (NSString *)randomSessionIdentifier;

/// Returns the session identifier of the document, issuing a new one if the document is not registered yet.
- (NSString *)registerDocument:(NSDocument *)document;

- (void)unregisterDocument:(NSDocument *)document;

- (nullable NSString *)sessionIdentifierForDocument:(NSDocument *)document;

- (nullable NSDocument *)documentForSessionIdentifier:(NSString *)sessionIdentifier;

@end

NS_ASSUME_NONNULL_END
