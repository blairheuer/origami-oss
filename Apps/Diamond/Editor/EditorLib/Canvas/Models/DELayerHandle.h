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

#ifndef DE_DELayerHandle_h
#define DE_DELayerHandle_h

#import <Foundation/Foundation.h>

#import <Utils/DDefines.h>

typedef NS_ENUM(NSUInteger, DELayerHandle) {
  DELayerHandleTopLeft,
  DELayerHandleTopCenter,
  DELayerHandleTopRight,
  DELayerHandleMidLeft,
  DELayerHandleMidRight,
  DELayerHandleBottomLeft,
  DELayerHandleBottomCenter,
  DELayerHandleBottomRight,
  DELayerHandleAddInteraction,
  DELayerHandleAny,
};

typedef NS_ENUM(NSUInteger, DELayerHandleAction) {
  DELayerHandleActionRotate,
  DELayerHandleActionScale,
};

// Returns the position on a 1x1 rect that the handle sits at
static inline CGPoint layerHandleAnchorPoint(DELayerHandle handle)
{
  struct {
    DELayerHandle handle;
    CGPoint anchor;
  } DEHandleAnchorLUT[] = {
    {DELayerHandleTopLeft, CGPointZero},
    {DELayerHandleTopCenter, CGPointMake(0.5, 0)},
    {DELayerHandleTopRight, CGPointMake(1, 0)},
    {DELayerHandleMidLeft, CGPointMake(0, 0.5)},
    {DELayerHandleMidRight, CGPointMake(1, 0.5)},
    {DELayerHandleBottomLeft, CGPointMake(0, 1)},
    {DELayerHandleBottomCenter, CGPointMake(0.5, 1)},
    {DELayerHandleBottomRight, CGPointMake(1, 1)},
    {DELayerHandleAddInteraction, CGPointMake(1, 0.5)},
  };

  // Lookup and find the anchor
  for (NSUInteger i = 0; i < ARRAY_COUNT(DEHandleAnchorLUT); i++) {
    if (DEHandleAnchorLUT[i].handle == handle) {
      return DEHandleAnchorLUT[i].anchor;
    }
  }
  return CGPointZero;
}

// Given a handle, this will return the opposite/mirrored handle
static inline DELayerHandle layerHandleOppositeHandleHorizontally(DELayerHandle handle)
{
  struct {
    DELayerHandle first;
    DELayerHandle second;
  } DEMirroredHandleLUT[] = {
    {DELayerHandleTopLeft, DELayerHandleTopRight},
    {DELayerHandleTopCenter, DELayerHandleTopCenter},
    {DELayerHandleTopRight, DELayerHandleTopLeft},
    {DELayerHandleMidLeft, DELayerHandleMidRight},
    {DELayerHandleMidRight, DELayerHandleMidLeft},
    {DELayerHandleBottomLeft, DELayerHandleBottomRight},
    {DELayerHandleBottomCenter, DELayerHandleBottomCenter},
    {DELayerHandleBottomRight, DELayerHandleBottomLeft},
  };

  // Lookup and find the anchor
  for (NSUInteger i = 0; i < ARRAY_COUNT(DEMirroredHandleLUT); i++) {
    if (DEMirroredHandleLUT[i].first == handle) {
      return DEMirroredHandleLUT[i].second;
    }
  }
  return DELayerHandleAny;
}

static inline DELayerHandle layerHandleOppositeHandleVertically(DELayerHandle handle)
{
  struct {
    DELayerHandle first;
    DELayerHandle second;
  } DEMirroredHandleLUT[] = {
    {DELayerHandleTopLeft, DELayerHandleBottomLeft},
    {DELayerHandleTopCenter, DELayerHandleBottomCenter},
    {DELayerHandleTopRight, DELayerHandleBottomRight},
    {DELayerHandleMidLeft, DELayerHandleMidLeft},
    {DELayerHandleMidRight, DELayerHandleMidRight},
    {DELayerHandleBottomLeft, DELayerHandleTopLeft},
    {DELayerHandleBottomCenter, DELayerHandleTopCenter},
    {DELayerHandleBottomRight, DELayerHandleTopRight},
  };

  // Lookup and find the anchor
  for (NSUInteger i = 0; i < ARRAY_COUNT(DEMirroredHandleLUT); i++) {
    if (DEMirroredHandleLUT[i].first == handle) {
      return DEMirroredHandleLUT[i].second;
    }
  }
  return DELayerHandleAny;
}

static inline BOOL layerHandleIsOnHorizontalAxis(DELayerHandle handle)
{
  return handle == DELayerHandleMidLeft || handle == DELayerHandleMidRight;
}

static inline BOOL layerHandleIsOnVerticalAxis(DELayerHandle handle)
{
  return handle == DELayerHandleTopCenter || handle == DELayerHandleBottomCenter;
}

static inline BOOL layerHandleIsOnEdge(DELayerHandle handle)
{
  return layerHandleIsOnHorizontalAxis(handle) || layerHandleIsOnVerticalAxis(handle);
}

#endif // DE_DELayerHandle_h
