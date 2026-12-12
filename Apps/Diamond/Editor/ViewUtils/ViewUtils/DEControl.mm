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

#import "DEControl.h"

#import <array>

#import <objc/runtime.h>

#import <Utils/DSetterDefines.h>
#import <folly/container/F14Map.h>

#import "DETargetAction.h"

static void _enumerateMask(DEControlEvents mask, void (^block)(DEControlEvents value, BOOL *stop))
{
  if (!block) {
    return;
  }
  std::array<DEControlEvents, 6> list {{DEControlEventMouseDown,
                                        DEControlEventMouseUpInside,
                                        DEControlEventMouseUpOutside,
                                        DEControlEventKeyDown,
                                        DEControlEventKeyUp,
                                        DEControlEventValueChanged}};
  BOOL stop = NO;
  for (DEControlEvents e : list) {
    if ((mask & e) == e) {
      block(e, &stop);
      if (stop) {
        break;
      }
    }
  }
}

@implementation DEControl {
  folly::F14FastMap<DEControlEvents, NSMutableSet<DETargetAction *> *> _targetActions;
}

- (instancetype)initWithFrame:(CGRect)frame
{
  self = [super initWithFrame:frame];
  if (!self) {
    return nil;
  }

  _enabled = YES;
  return self;
}

#pragma mark - Properties

- (void)setEnabled:(BOOL)enabled
{
  DSetterReturnIfSameValue(_enabled, enabled);
  _enabled = enabled;
  [self setNeedsDisplay:YES];
}

- (void)setSelected:(BOOL)selected
{
  DSetterReturnIfSameValue(_selected, selected);
  _selected = selected;
  [self setNeedsDisplay:YES];
}

- (void)setHighlighted:(BOOL)highlighted
{
  DSetterReturnIfSameValue(_highlighted, highlighted) _highlighted = highlighted;
  [self setNeedsDisplay:YES];
}

- (DEControlState)state
{
  DEControlState state = self.selected ? DEControlStateSelected : DEControlStateNormal;
  if (self.highlighted) {
    state |= DEControlStateHighlighted;
  }
  if (!self.enabled) {
    state |= DEControlStateDisabled;
  }
  return state;
}

#pragma mark - Target-Action

- (void)addTarget:(id)target action:(SEL)action
{
  [self addTarget:target action:action forControlEvents:DEControlEventMouseUpInside];
}

- (void)addTarget:(nullable id)target action:(SEL)action forControlEvents:(DEControlEvents)controlEvents
{
  if (!action) {
    return;
  }
  _enumerateMask(controlEvents, ^(DEControlEvents value, BOOL *stop) {
    auto it = self->_targetActions.find(value);
    if (it != self->_targetActions.end()) {
      [it->second addObject:[[DETargetAction alloc] initWithTarget:target action:action]];
    } else {
      self->_targetActions.emplace(
        value,
        [[NSMutableSet alloc] initWithObjects:[[DETargetAction alloc] initWithTarget:target action:action], nil]);
    }
  });
}

- (void)removeTarget:(id)target action:(SEL)action forControlEvents:(DEControlEvents)controlEvents
{
  _enumerateMask(controlEvents, ^(DEControlEvents value, BOOL *stop) {
    auto it = self->_targetActions.find(value);
    if (it != self->_targetActions.end()) {
      if (!target && !action) {
        [it->second removeAllObjects];
      } else {
        NSMutableSet<DETargetAction *> *toRemove = [NSMutableSet new];
        for (DETargetAction *pair in it->second) {
          if (!action || (action && sel_isEqual(pair.action, action))) {
            if (!target && pair.type == DETargetActionTypeNilTargeted) {
              [toRemove addObject:pair];
            } else if (target && pair.type == DETargetActionTypeNonNilTargeted) {
              [toRemove addObject:pair];
            }
          }
        }
        [it->second minusSet:toRemove];
      }
    }
  });
}

- (NSArray<NSString *> *)actionsForTarget:(nullable id)target forControlEvent:(DEControlEvents)controlEvent
{
  NSMutableArray<NSString *> *actions = [NSMutableArray new];
  [self
    enumerateTargetActions:^(id _Nullable t, SEL _Nonnull a) {
      if (t == target) {
        [actions addObject:NSStringFromSelector(a)];
      }
    }
           forControlEvent:controlEvent];
  return actions;
}

- (void)sendActionsForControlEvent:(DEControlEvents)controlEvent
{
  NSApplication *app = [NSApplication sharedApplication];
  [self
    enumerateTargetActions:^(id _Nullable t, SEL _Nonnull a) {
      [app sendAction:a to:t from:self];
    }
           forControlEvent:controlEvent];
}

- (void)enumerateTargetActions:(void (^)(id _Nullable, SEL))block forControlEvent:(DEControlEvents)controlEvent
{
  if (!block) {
    return;
  }
  auto it = self->_targetActions.find(controlEvent);
  if (it != self->_targetActions.end()) {
    for (DETargetAction *pair in
         [it->second copy]) { // We might try to remove while enumerating, copy to avoid re-entrancy problems.
      id target = pair.target;
      if ((!target && pair.type == DETargetActionTypeNilTargeted) ||
          (target && pair.type == DETargetActionTypeNonNilTargeted)) {
        block(target, pair.action);
      }
    }
  }
}

@end
