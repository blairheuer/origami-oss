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

#import "DRCursor.h"

#if !TARGET_OS_IPHONE

#import <DEReportObjC/DEReportObjC.h>

NS_ASSUME_NONNULL_BEGIN

#pragma mark - DRCursorManagerState

@interface DRCursorManagerState : NSObject
@property (nonatomic, readwrite, strong) NSCursor *cursor;
@property (nonatomic, readwrite, assign) BOOL hidden;
@end

@implementation DRCursorManagerState

- (instancetype)initWithCursor:(NSCursor *)cursor hidden:(BOOL)hidden
{
  if (self = [super init]) {
    _cursor = cursor;
    _hidden = hidden;
  }
  return self;
}

@end

#pragma mark - DRCursorManager

@interface DRCursorManager : NSObject
@end

@implementation DRCursorManager {
  NSMutableDictionary<DRCursorContextTag *, DRCursorManagerState *> *_states;
  NSMapTable<NSCursor *, DRCursor *> *_internalToExternalCursorMap;
  BOOL _hidden;
  DRCursorContextTag *_Nullable _activeTag;
}

+ (instancetype)cursorManager
{
  static DRCursorManager *cursorManager;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    cursorManager = [[self alloc] init];
  });
  return cursorManager;
}

- (instancetype)init
{
  if (self = [super init]) {
    _states = [NSMutableDictionary dictionary];
    _internalToExternalCursorMap = [NSMapTable weakToWeakObjectsMapTable];
    [_internalToExternalCursorMap setObject:[DRCursor arrowCursor] forKey:[NSCursor arrowCursor]];
    [_internalToExternalCursorMap setObject:[DRCursor IBeamCursor] forKey:[NSCursor IBeamCursor]];
    [_internalToExternalCursorMap setObject:[DRCursor pointingHandCursor] forKey:[NSCursor pointingHandCursor]];
    [_internalToExternalCursorMap setObject:[DRCursor closedHandCursor] forKey:[NSCursor closedHandCursor]];
    [_internalToExternalCursorMap setObject:[DRCursor openHandCursor] forKey:[NSCursor openHandCursor]];
    [_internalToExternalCursorMap setObject:[DRCursor resizeLeftCursor] forKey:[NSCursor resizeLeftCursor]];
    [_internalToExternalCursorMap setObject:[DRCursor resizeRightCursor] forKey:[NSCursor resizeRightCursor]];
    [_internalToExternalCursorMap setObject:[DRCursor resizeLeftRightCursor] forKey:[NSCursor resizeLeftRightCursor]];
    [_internalToExternalCursorMap setObject:[DRCursor resizeUpCursor] forKey:[NSCursor resizeUpCursor]];
    [_internalToExternalCursorMap setObject:[DRCursor resizeDownCursor] forKey:[NSCursor resizeDownCursor]];
    [_internalToExternalCursorMap setObject:[DRCursor resizeUpDownCursor] forKey:[NSCursor resizeUpDownCursor]];
    [_internalToExternalCursorMap setObject:[DRCursor crosshairCursor] forKey:[NSCursor crosshairCursor]];
    [_internalToExternalCursorMap setObject:[DRCursor disappearingItemCursor] forKey:[NSCursor disappearingItemCursor]];
    [_internalToExternalCursorMap setObject:[DRCursor operationNotAllowedCursor]
                                     forKey:[NSCursor operationNotAllowedCursor]];
    [_internalToExternalCursorMap setObject:[DRCursor dragLinkCursor] forKey:[NSCursor dragLinkCursor]];
    [_internalToExternalCursorMap setObject:[DRCursor dragCopyCursor] forKey:[NSCursor dragCopyCursor]];
    [_internalToExternalCursorMap setObject:[DRCursor contextualMenuCursor] forKey:[NSCursor contextualMenuCursor]];
    [_internalToExternalCursorMap setObject:[DRCursor IBeamCursorForVerticalLayout]
                                     forKey:[NSCursor IBeamCursorForVerticalLayout]];
  }
  return self;
}

- (void)pop
{
  DEReportMustFixIfNotMainThread();

  if (_activeTag == nil) {
    [NSCursor pop];
    [self _unhide:nil];
  }
}

- (void)pop:(DRCursor *)cursor
{
  DEReportMustFixIfNotMainThread();

  if (_activeTag == nil) {
    [cursor.cursor pop];
    [self _unhide:nil];
  }
}

- (void)push:(DRCursor *)cursor
{
  DEReportMustFixIfNotMainThread();

  if (_activeTag == nil) {
    [_internalToExternalCursorMap setObject:cursor forKey:cursor.cursor];
    [self _unhide:nil];
    [cursor.cursor push];
  }
}

- (void)setTo:(DRCursor *)cursor withTag:(DRCursorContextTag *_Nullable)tag
{
  DEReportMustFixIfNotMainThread();

  [_internalToExternalCursorMap setObject:cursor forKey:cursor.cursor];
  [self _setTo:cursor.cursor withTag:tag];
}

- (void)_setTo:(NSCursor *)cursor withTag:(DRCursorContextTag *_Nullable)tag
{
  if (tag == _activeTag) {
    [self _unhide:tag];
    [cursor set];
  } else if (tag != nil) {
    [_states setObject:[[DRCursorManagerState alloc] initWithCursor:cursor hidden:false] forKey:tag];
  }
}

- (void)hide:(DRCursorContextTag *_Nullable)tag
{
  DEReportMustFixIfNotMainThread();

  [self _hide:tag];
}

- (void)_hide:(DRCursorContextTag *_Nullable)tag
{
  if (tag == _activeTag || tag == nil) {
    if (!_hidden) {
      [NSCursor hide];
      _hidden = YES;
    }
  } else {
    NSCursor *oldCursor = [NSCursor arrowCursor];
    DRCursorManagerState *oldState = [_states objectForKey:tag];
    if (oldState != nil) {
      oldCursor = oldState.cursor;
    }
    [_states setObject:[[DRCursorManagerState alloc] initWithCursor:oldCursor hidden:true] forKey:tag];
  }
}

- (void)unhide:(DRCursorContextTag *_Nullable)tag
{
  DEReportMustFixIfNotMainThread();

  [self _unhide:tag];
}

- (void)_unhide:(DRCursorContextTag *_Nullable)tag
{
  if (tag == _activeTag || tag == nil) {
    if (_hidden) {
      [NSCursor unhide];
      _hidden = NO;
    }
  } else {
    NSCursor *oldCursor = [NSCursor arrowCursor];
    DRCursorManagerState *oldState = [_states objectForKey:tag];
    if (oldState != nil) {
      oldCursor = oldState.cursor;
    }
    [_states setObject:[[DRCursorManagerState alloc] initWithCursor:oldCursor hidden:false] forKey:tag];
  }
}

- (BOOL)isHidden
{
  DEReportMustFixIfNotMainThread();

  return _hidden;
}

- (nullable DRCursor *)currentCursor
{
  DEReportMustFixIfNotMainThread();

  return [_internalToExternalCursorMap objectForKey:[NSCursor currentCursor]];
}

- (void)clearActiveTag:(DRCursorContextTag *)tag
{
  DEReportMustFixIfNotMainThread();

  // No-op if not already the active tag.
  if (tag != _activeTag) {
    return;
  }

  _activeTag = nil;

  // Reset cursor so that anything for the active tag is cleared.
  [self _setTo:[NSCursor arrowCursor] withTag:nil];
}

- (void)setActiveTag:(DRCursorContextTag *)tag
{
  DEReportMustFixIfNotMainThread();

  // No-op if already the active tag.
  if (tag == _activeTag) {
    return;
  }

  _activeTag = tag;

  // Restore previous state, if any.
  if (DRCursorManagerState *const state = [_states objectForKey:tag]) {
    if (state.cursor) {
      [self _setTo:state.cursor withTag:tag];
    }
    if (state.hidden) {
      [self _hide:tag];
    }
  }
}

@end

#pragma mark - DRCursor

@implementation DRCursor

+ (void)hide
{
  [self hide:nil];
}

+ (void)hide:(DRCursorContextTag *_Nullable)tag
{
  [[DRCursorManager cursorManager] hide:tag];
}

+ (void)unhide
{
  [self unhide:nil];
}

+ (void)unhide:(DRCursorContextTag *_Nullable)tag
{
  [[DRCursorManager cursorManager] unhide:tag];
}

+ (void)pop
{
  [[DRCursorManager cursorManager] pop];
}

+ (void)clearActiveTag:(DRCursorContextTag *)tag
{
  [[DRCursorManager cursorManager] clearActiveTag:tag];
}

+ (void)setActiveTag:(DRCursorContextTag *)tag
{
  [[DRCursorManager cursorManager] setActiveTag:tag];
}

+ (BOOL)isHidden
{
  return [[DRCursorManager cursorManager] isHidden];
}

+ (nullable instancetype)currentCursor
{
  return [[DRCursorManager cursorManager] currentCursor];
}

- (instancetype)_initWithCursor:(NSCursor *)cursor
{
  if (self = [super init]) {
    _cursor = cursor;
  }
  return self;
}

- (instancetype)initWithImage:(NSImage *)newImage hotSpot:(NSPoint)point
{
  return [self _initWithCursor:[[NSCursor alloc] initWithImage:newImage hotSpot:point]];
}

- (void)push
{
  [[DRCursorManager cursorManager] push:self];
}

- (void)pop
{
  [[DRCursorManager cursorManager] pop:self];
}

- (void)set
{
  [self set:nil];
}

- (void)set:(DRCursorContextTag *_Nullable)tag
{
  [[DRCursorManager cursorManager] setTo:self withTag:tag];
}

+ (DRCursor *)arrowCursor
{
  static DRCursor *cursor;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    cursor = [[DRCursor alloc] _initWithCursor:[NSCursor arrowCursor]];
  });
  return cursor;
}

+ (DRCursor *)IBeamCursor
{
  static DRCursor *cursor;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    cursor = [[DRCursor alloc] _initWithCursor:[NSCursor IBeamCursor]];
  });
  return cursor;
}

+ (DRCursor *)pointingHandCursor
{
  static DRCursor *cursor;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    cursor = [[DRCursor alloc] _initWithCursor:[NSCursor pointingHandCursor]];
  });
  return cursor;
}

+ (DRCursor *)closedHandCursor
{
  static DRCursor *cursor;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    cursor = [[DRCursor alloc] _initWithCursor:[NSCursor closedHandCursor]];
  });
  return cursor;
}

+ (DRCursor *)openHandCursor
{
  static DRCursor *cursor;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    cursor = [[DRCursor alloc] _initWithCursor:[NSCursor openHandCursor]];
  });
  return cursor;
}

+ (DRCursor *)resizeLeftCursor
{
  static DRCursor *cursor;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    cursor = [[DRCursor alloc] _initWithCursor:[NSCursor resizeLeftCursor]];
  });
  return cursor;
}

+ (DRCursor *)resizeRightCursor
{
  static DRCursor *cursor;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    cursor = [[DRCursor alloc] _initWithCursor:[NSCursor resizeRightCursor]];
  });
  return cursor;
}

+ (DRCursor *)resizeLeftRightCursor
{
  static DRCursor *cursor;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    cursor = [[DRCursor alloc] _initWithCursor:[NSCursor resizeLeftRightCursor]];
  });
  return cursor;
}

+ (DRCursor *)resizeUpCursor
{
  static DRCursor *cursor;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    cursor = [[DRCursor alloc] _initWithCursor:[NSCursor resizeUpCursor]];
  });
  return cursor;
}

+ (DRCursor *)resizeDownCursor
{
  static DRCursor *cursor;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    cursor = [[DRCursor alloc] _initWithCursor:[NSCursor resizeDownCursor]];
  });
  return cursor;
}

+ (DRCursor *)resizeUpDownCursor
{
  static DRCursor *cursor;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    cursor = [[DRCursor alloc] _initWithCursor:[NSCursor resizeUpDownCursor]];
  });
  return cursor;
}

+ (DRCursor *)crosshairCursor
{
  static DRCursor *cursor;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    cursor = [[DRCursor alloc] _initWithCursor:[NSCursor crosshairCursor]];
  });
  return cursor;
}

+ (DRCursor *)disappearingItemCursor
{
  static DRCursor *cursor;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    cursor = [[DRCursor alloc] _initWithCursor:[NSCursor disappearingItemCursor]];
  });
  return cursor;
}

+ (DRCursor *)operationNotAllowedCursor
{
  static DRCursor *cursor;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    cursor = [[DRCursor alloc] _initWithCursor:[NSCursor operationNotAllowedCursor]];
  });
  return cursor;
}

+ (DRCursor *)dragLinkCursor
{
  static DRCursor *cursor;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    cursor = [[DRCursor alloc] _initWithCursor:[NSCursor dragLinkCursor]];
  });
  return cursor;
}

+ (DRCursor *)dragCopyCursor
{
  static DRCursor *cursor;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    cursor = [[DRCursor alloc] _initWithCursor:[NSCursor dragCopyCursor]];
  });
  return cursor;
}

+ (DRCursor *)contextualMenuCursor
{
  static DRCursor *cursor;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    cursor = [[DRCursor alloc] _initWithCursor:[NSCursor contextualMenuCursor]];
  });
  return cursor;
}

+ (DRCursor *)IBeamCursorForVerticalLayout
{
  static DRCursor *cursor;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    cursor = [[DRCursor alloc] _initWithCursor:[NSCursor IBeamCursorForVerticalLayout]];
  });
  return cursor;
}

+ (DRCursorContextTag *)viewerTag
{
  static DRCursorContextTag *tag;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    tag = (DRCursorContextTag *)@"viewer";
  });
  return tag;
}

@end

NS_ASSUME_NONNULL_END

#endif
