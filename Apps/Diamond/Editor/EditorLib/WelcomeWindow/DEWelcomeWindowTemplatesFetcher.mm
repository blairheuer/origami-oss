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

#import "DEWelcomeWindowTemplatesFetcher.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Utils/DESafeAccess.h>
#import <Utils/DPair.h>
#import <Utils/NSError+DEAdditions.h>
#import <WelcomeWindowCore/DEWelcomeWindowItem+JSON.h>

NS_ASSUME_NONNULL_BEGIN

static NSString *const kDEWelcomeWindowExternalSubdir = @"WelcomeWindowExternal";
static NSString *const kDEWelcomeWindowInternalSubdir = @"WelcomeWindowInternal";

@implementation DEWelcomeWindowTemplatesFetcher {
  NSArray<DPair<NSString *, NSString *> *> *_resources;
  NSString *_fileName;
  BOOL _includesAllFilter;

  DEWelcomeWindowFetcherSuccessBlock _successBlock;
  DEWelcomeWindowFetcherFailureBlock _failureBlock;

  NSArray<NSString *> *_filters;
  NSArray<DEWelcomeWindowItem *> *_items;
}

+ (instancetype)templatesFetcher
{
  auto fetcher = [DEWelcomeWindowTemplatesFetcher new];
  if (!fetcher) {
    return nil;
  }

  fetcher->_fileName = @"templates";
  fetcher->_resources = @[ [DPair newWithFirst:@"templates" second:kDEWelcomeWindowExternalSubdir] ];
  fetcher->_includesAllFilter = NO;

  return fetcher;
}

+ (instancetype)tutorialsFetcher
{
  auto fetcher = [DEWelcomeWindowTemplatesFetcher new];
  if (!fetcher) {
    return nil;
  }
  fetcher->_fileName = @"tutorials";
  fetcher->_resources = @[ [DPair newWithFirst:fetcher->_fileName second:kDEWelcomeWindowExternalSubdir] ];
  fetcher->_includesAllFilter = YES;

  return fetcher;
}

+ (instancetype)examplesFetcher
{
  auto fetcher = [DEWelcomeWindowTemplatesFetcher new];
  if (!fetcher) {
    return nil;
  }
  fetcher->_fileName = @"examples";
  fetcher->_resources = @[ [DPair newWithFirst:fetcher->_fileName second:kDEWelcomeWindowExternalSubdir] ];
  fetcher->_includesAllFilter = YES;

  return fetcher;
}

- (NSString *)fileName
{
  return _fileName;
}

static NSArray<NSString *> *_getFiltersFromItems(NSArray<DEWelcomeWindowItem *> *items)
{
  NSMutableOrderedSet<NSString *> *filters = [NSMutableOrderedSet new];
  for (DEWelcomeWindowItem *item in items) {
    __block NSOrderedSet *_tags;
    [item
      matchTemplate:^(DEWelcomeWindowTemplateModel *_Nonnull model) {
        _tags = model.tags;
      }
          component:nil];
    if (_tags.count > 0) {
      [filters addObjectsFromArray:_tags.array];
    }
  }
  return [filters array];
}

static NSArray<DEWelcomeWindowItem *> *_Nullable _fetchItemsSyncForResource(NSString *resourceName,
                                                                            NSString *subdir,
                                                                            NSError *__autoreleasing *error)
{
  NSURL *url = [[NSBundle bundleForClass:[DEWelcomeWindowTemplatesFetcher class]] URLForResource:resourceName
                                                                                   withExtension:@"json"
                                                                                    subdirectory:subdir];

  if (!url) {
    *error = [NSError fileNotFound:resourceName];
    return nil;
  }

  NSData *data = [NSData dataWithContentsOfURL:url options:NSDataReadingMappedIfSafe error:error];
  if (!data) {
    return nil;
  }

  NSArray<id> *templatesJSON = DESafeArray([NSJSONSerialization JSONObjectWithData:data
                                                                           options:kNilOptions
                                                                             error:error]);
  if (!templatesJSON) {
    return nil;
  }

  NSMutableArray<DEWelcomeWindowItem *> *items = [NSMutableArray arrayWithCapacity:templatesJSON.count];
  for (id object in templatesJSON) {
    if (auto item = [DEWelcomeWindowItem valueWithJSONDictionary:object subdir:subdir error:error]) {
      [items addObject:item];
    } else {
      return nil;
    }
  }

  return items;
}

- (void)fetch
{
  auto successBlock = _successBlock;
  if (successBlock == nil) {
    DEReportMustFix(@"Should not call fetch before setting successBlock.");
    return;
  }
  auto failureBlock = _failureBlock;
  if (failureBlock == nil) {
    DEReportMustFix(@"Should not call fetch before setting failureBlock.");
    return;
  }

  dispatch_queue_t queue = dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0);

  auto __weak weakSelf = self;

  // If we already have items and filters use the cached data.
  if (_items && _filters) {
    dispatch_async(queue, ^{
      if (auto strongSelf = weakSelf) {
        successBlock(strongSelf->_items, strongSelf->_filters);
      }
    });
    return;
  }

  NSArray<DPair<NSString *, NSString *> *> *resources = [_resources copy];
  NSString *fileName = _fileName;
  BOOL includesAllFilter = _includesAllFilter;
  dispatch_async(queue, ^{
    NSError *err = nil;

    NSArray<DEWelcomeWindowItem *> *items = [NSArray new];

    for (DPair<NSString *, NSString *> *resourceSubDirPair in resources) {
      auto tmpItems = _fetchItemsSyncForResource(resourceSubDirPair.first, resourceSubDirPair.second, &err);
      if (tmpItems) {
        items = [items arrayByAddingObjectsFromArray:tmpItems];
      } else {
        items = nil;
        break;
      }
    }

    if (items) {
      NSArray<NSString *> *filters = _getFiltersFromItems(items);
      if (includesAllFilter) {
        filters = [@[ @"All" ] arrayByAddingObjectsFromArray:filters];
      }
      if (auto strongSelf = weakSelf) {
        strongSelf->_items = [items copy];
        strongSelf->_filters = [filters copy];
      }
      successBlock(items, filters);
    } else {
      failureBlock(fileName, err);
    }
  });
}

- (void)setFetchSuccessBlock:(nullable DEWelcomeWindowFetcherSuccessBlock)successBlock
{
  _successBlock = successBlock;
}

- (void)setFetchFailureBlock:(nullable DEWelcomeWindowFetcherFailureBlock)failureBlock
{
  _failureBlock = failureBlock;
}

- (BOOL)includesAllFilter
{
  return _includesAllFilter;
}

@end

NS_ASSUME_NONNULL_END
