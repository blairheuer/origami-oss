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

#import "DECanvasArtboardDragController.h"

@implementation DECanvasArtboardDragController {
  BOOL _duplicating;
  DEIdentifier _originalID;
  DEIdentifier _artboardID;
}

- (instancetype)initWithArtboardToDrag:(DEIdentifier)artboard duplicate:(BOOL)duplicate
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _duplicating = duplicate;
  _originalID = artboard;
  _artboardID = artboard;

  return self;
}

- (void)artboardWasDuplicatedWithNewIdentifier:(DEIdentifier)identifier
{
  _artboardID = identifier;
}

- (BOOL)waitingToDuplicateArtboard
{
  return _duplicating && _artboardID == _originalID;
}

- (DEIdentifier)artboardIdentifier
{
  return _artboardID;
}

@end
