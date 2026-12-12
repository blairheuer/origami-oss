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

#import "DEPatchLibrarySource.h"

NSString *const DEPatchLibraryLocalComponentSourceName = @"Document Components";
NSString *const DEPatchLibraryUserComponentSourceName = @"User Library";

@implementation DEPatchLibrarySource

+ (instancetype)sourceWithName:(NSString *)localizedName
                       baseURL:(NSURL *)baseURL
                    sourceType:(DEPatchLibrarySourceType)type
{
  DEPatchLibrarySource *source = [DEPatchLibrarySource new];

  source->_localizedName = [localizedName copy];
  source->_baseURL = [baseURL copy];
  source->_type = type;

  return source;
}

- (id)copyWithZone:(NSZone *)zone
{
  return self;
}

- (NSString *)description
{
  return [NSString stringWithFormat:@"<Source:\"%@\" type:%d from:%@>", _localizedName, (int)_type, _baseURL];
}

- (BOOL)canDeleteSource
{
  return _type != DEPatchLibrarySourceTypeCore;
}

- (BOOL)isEqualToSource:(DEPatchLibrarySource *)source
{
  return (_baseURL == source.baseURL || [_baseURL isEqual:source->_baseURL]) && (_type == source.type);
}

@end
