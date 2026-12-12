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

#import <algorithm>
#import <set>

#import <Foundation/Foundation.h>

#import <folly/container/F14Map.h>
#import <folly/container/F14Set.h>

namespace diamond {
// This is an experiment in making a std::back_inserter that writes to an NSArray so I can use std::transform(...)
struct NSArrayWriter {
  using value_type = __strong id;

  NSArrayWriter(size_t capacity)
    : outputArray_([[NSMutableArray alloc] initWithCapacity:capacity]) { };

  NSArrayWriter()
    : outputArray_([[NSMutableArray alloc] init]) { };

  NSArrayWriter(NSMutableArray *outputArray)
    : outputArray_(outputArray) { };

  void push_back(id p)
  {
    [outputArray_ addObject:p];
  }

  template <typename iterA, typename T>
  NSArrayWriter(iterA begin, iterA end, T transform)
    : NSArrayWriter(std::distance(begin, end))
  {
    std::transform(begin, end, std::back_inserter(*this), transform);
  }

  template <typename Collection, typename T>
  NSArrayWriter(const Collection &c, T transform)
    : NSArrayWriter(c.begin(), c.end(), transform) {};

  operator NSMutableArray *() const
  {
    return outputArray_;
  };

private:
  NSMutableArray *outputArray_;
};

struct NSDictionaryWriter {
  using value_type = std::pair<__strong id, __strong id>;

  NSDictionaryWriter(size_t capacity)
    : dict_([[NSMutableDictionary alloc] initWithCapacity:capacity]) { };

  NSDictionaryWriter()
    : dict_([[NSMutableDictionary alloc] init]) { };

  NSDictionaryWriter(NSMutableDictionary *output)
    : dict_(output) { };

  void push_back(const value_type &p)
  {
    [dict_ setObject:p.second forKey:p.first];
  }

  void push_back(value_type &&p)
  {
    [dict_ setObject:p.second forKey:p.first];
  }

  // For some reason std::map, iterators don't support (end - begin)
  template <typename Collection, typename T>
  NSDictionaryWriter(const Collection &c, T transform)
    : NSDictionaryWriter(c.size())
  {
    std::transform(c.begin(), c.end(), std::back_inserter(*this), transform);
  };

  operator NSMutableDictionary *() const
  {
    return dict_;
  };

private:
  NSMutableDictionary *dict_;
};

struct NSSetWriter {
  using value_type = __strong id;

  NSSetWriter(size_t capacity)
    : set_([[NSMutableSet alloc] initWithCapacity:capacity]) { };

  NSSetWriter()
    : set_([[NSMutableSet alloc] init]) { };

  NSSetWriter(NSMutableSet *output)
    : set_(output) { };

  void push_back(const value_type &p)
  {
    [set_ addObject:p];
  }

  void push_back(value_type &&p)
  {
    [set_ addObject:p];
  }

  // For some reason std::map, iterators don't support (end - begin)
  template <typename Collection, typename T>
  NSSetWriter(const Collection &c, T transform)
    : NSSetWriter(c.size())
  {
    std::transform(c.begin(), c.end(), std::back_inserter(*this), transform);
  };

  operator NSMutableSet *() const
  {
    return set_;
  };

private:
  NSMutableSet *set_;
};

template <typename MapT> struct NSDictionaryReader {
  template <typename Transform> NSDictionaryReader(NSDictionary<id, id> *dic, Transform transform)
  {
    for (id key in dic) {
      map_.insert(std::move(transform(std::make_pair(key, dic[key]))));
    }
  };

  operator const MapT &() const
  {
    return map_;
  };

private:
  MapT map_;
};

template <typename T> struct NSArrayReader {
  template <typename Transform> NSArrayReader(NSArray *a, Transform transform)
  {
    vec_.reserve(a.count);
    for (id obj in a) {
      vec_.push_back(std::move(transform(obj)));
    }
  };

  operator const std::vector<T> &() const
  {
    return vec_;
  };

private:
  std::vector<T> vec_;
};

template <typename SetT> struct NSSetReader {
  template <typename Transform> NSSetReader(NSSet *a, Transform transform)
  {
    for (id obj in a) {
      set_.insert(std::move(transform(obj)));
    }
  };

  operator const SetT &() const
  {
    return set_;
  };

private:
  SetT set_;
};
} // namespace diamond
