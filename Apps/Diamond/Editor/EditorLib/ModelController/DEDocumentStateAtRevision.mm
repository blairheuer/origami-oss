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

#import "DEDocumentStateAtRevision.h"

NS_ASSUME_NONNULL_BEGIN

@implementation DEDocumentStateAtRevision

- (instancetype)initWithRevision:(uint64_t)revision
                     composition:(DEComposition *)composition
                staticPortValues:(NSDictionary<NSNumber *, DEValue *> *)staticPortValues
                  changedPortIDs:(NSSet<NSNumber *> *)changedPortIDs
{
  self = [super init];
  if (self) {
    _revision = revision;
    _composition = composition;
    _staticPortValues = [staticPortValues copy];
    _changedPortIDs = [changedPortIDs copy];
  }
  return self;
}

@end

NS_ASSUME_NONNULL_END
