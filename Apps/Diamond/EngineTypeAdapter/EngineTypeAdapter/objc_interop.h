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

#pragma once

#ifdef __OBJC__

#import <TargetConditionals.h>

#import <EngineTypeAdapter/DResourceReference.h>
#import <EngineTypeAdapter/objc_collections_interop.h>
#import <diamond/foundation/defs.h>
#import <diamond/foundation/unstructured.h>

#if TARGET_OS_IPHONE
#import <UIKit/UIKit.h>
#else
#import <AppKit/AppKit.h>
#endif

namespace diamond {
#pragma mark - Conversions

static inline NSString *toNSString(const std::string &v)
{
  return [[NSString alloc] initWithBytes:v.data() length:v.length() encoding:NSUTF8StringEncoding];
}

static inline NSString *toNSString(std::string_view v)
{
  return [[NSString alloc] initWithBytes:v.data() length:v.length() encoding:NSUTF8StringEncoding];
}

static inline NSString *toNSString(const char *s)
{
  std::string_view v {s};
  return toNSString(v);
}

static inline const std::string fromNSString(NSString *const s)
{
  const char *utf8String =
    s.UTF8String; // Can be NULL if the string is nil, empty, or invalid data. std::string(NULL) will crash
  return utf8String ? std::string(utf8String) : std::string();
}

static inline CGFloat toCGFloat(const diamond::engine::Float &f)
{
  return f == f ? (CGFloat)f : 0.0;
}

static inline float toFloat(const diamond::engine::Float &f)
{
  return f == f ? (float)f : 0.0;
}

static inline CGSize toCGSize(const diamond::engine::FloatVec2 &v)
{
  return (CGSize) {toCGFloat(v.x), toCGFloat(v.y)};
}

static inline diamond::engine::FloatVec2 fromCGSize(const CGSize &s)
{
  return {s.width, s.height};
}

static inline CGPoint toCGPoint(const diamond::engine::FloatVec2 &v)
{
  return (CGPoint) {toCGFloat(v.x), toCGFloat(v.y)};
}

static inline CGPoint toCGPoint(const diamond::engine::FloatVec3 &v)
{
  return (CGPoint) {toCGFloat(v.x), toCGFloat(v.y)};
}

static inline diamond::engine::FloatVec2 fromCGPoint(const CGPoint &p)
{
  return {p.x, p.y};
}

static inline diamond::engine::FloatVec2 fromCGVector(const CGVector &v)
{
  return {v.dx, v.dy};
}

static inline diamond::engine::Rectangle fromCGRect(const CGRect &rect)
{
  return diamond::engine::deRectangleMake(rect.origin.x, rect.origin.y, rect.size.width, rect.size.height);
}

static inline CGRect toCGRect(const diamond::engine::Rectangle &rect)
{
  return (CGRect) {{rect.xPos(), rect.yPos()}, {rect.width(), rect.height()}};
}

#pragma mark - Unstructured Conversion

/// Returns Objective-C objects that only represent valid JSON from Unstructured.
/// Use this if you are passing to something that expects JSON. Excludes ResourceReferences.
id jsonFromUnstructured(const engine::Unstructured &unst);

/// Returns Objective-C objects that only represents entire structure from Unstructured.
/// Use this if you are passing to something that understands all our values. Includes ResourceReferences.
id unstructuredFromCppType(const engine::Unstructured &unst);

#pragma mark - RawData from/to NSData

/// Converts from RawData to NSData.
/// NOTE: It does a hard copy of the data.
NSData *toNSData(const engine::RawData &data);

/// Converts from NSData to RawData
/// NOTE: It does a hard copy of the data.
engine::RawData fromNSData(NSData *const data);
} // namespace diamond

#endif
