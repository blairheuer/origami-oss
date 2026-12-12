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

#import <EditorLib/DEInspectorPortModelMatching.h>
#import <DiamondPreferences/DEPreferences.h>
#import <Utils/DDefines.h>

@protocol DEInspectorPortRowController;
@class DEResourceManager;
@class DEStyleLibrary;
@class DEValueFormatter;

namespace diamond::inspector {
using RowControllerReusePool = NSMutableArray<NSResponder<DEInspectorPortRowController> *> *;

struct RowControllerFactory {
public:
  using Block = NSResponder<DEInspectorPortRowController> * (^)();

  RowControllerFactory(Class c)
    : _class(c)
  {
  }

  RowControllerFactory(Block b)
    : _block(b)
  {
  }

  NSResponder<DEInspectorPortRowController> *operator()() const
  {
    if (_reusePool.count > 0) {
      NSResponder<DEInspectorPortRowController> *reused = [_reusePool lastObject];
      [_reusePool removeLastObject];
      return reused;
    }

    if (_class) {
      return [[_class alloc] init];
    } else if (_block) {
      return _block();
    }
    return nil;
  }

public:
  __unsafe_unretained Class _class = Nil;
  Block _block = nil;
  RowControllerReusePool _reusePool = [NSMutableArray array];
};

using RowControllerFactories = std::map<diamond::inspector::Predicate, RowControllerFactory>;

// Main Fn to get the row controller factories.
// We pass a weak creationContext so that if the creation block is invoked out of the context's scope then this won't crash
RowControllerFactories rowControllerFactories(__weak id creationContext,
                                              DEValueFormatter *valueFormatter,
                                              DEResourceManager *resourceManager,
                                              DEStyleLibrary *styleLibrary);
} // namespace diamond::inspector
