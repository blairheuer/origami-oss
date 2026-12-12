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

#import "objc_interop.h"

namespace diamond {
#pragma mark - Unstructured Conversion

static id _convertFromUnstructured(const engine::Unstructured &unst, const bool onlyJSON)
{
  switch (unst.type()) {
    case engine::Unstructured::Type::MAP:
      return NSDictionaryWriter(unst.asMap(), [onlyJSON](const auto &pr) -> NSDictionaryWriter::value_type {
        return
        {
          @(pr.first.c_str()), _convertFromUnstructured(pr.second, onlyJSON)
        };
      });
    case engine::Unstructured::Type::ARRAY: {
      NSMutableArray *a = [[NSMutableArray alloc] initWithCapacity:unst.asArray().size()];
      for (const engine::Unstructured &sub : unst.asArray()) {
        [a addObject:_convertFromUnstructured(sub, onlyJSON)];
      }
      return a;
    }
    case engine::Unstructured::Type::FLOAT:
      return @(unst.asFloat());
    case engine::Unstructured::Type::ID:
      return @(unst.asId());
    case engine::Unstructured::Type::INTEGER:
      return @(unst.asInteger());
    case engine::Unstructured::Type::BOOLEAN:
      return [NSNumber numberWithBool:unst.asBool()];
    case engine::Unstructured::Type::STRING:
      return @(unst.asString().c_str());
    case engine::Unstructured::Type::RESOURCE_REFERENCE:
      if (onlyJSON) {
        return [NSNull null];
      }
      return [DResourceReference newWithResourceReference:unst.asResource()];
    case engine::Unstructured::Type::UNDEFINED:
    default:
      return [NSNull null];
  }
}

id jsonFromUnstructured(const engine::Unstructured &unst)
{
  return _convertFromUnstructured(unst, true); // onlyJSON
}

id unstructuredFromCppType(const engine::Unstructured &unst)
{
  return _convertFromUnstructured(unst, false); // not onlyJSON
}

#pragma mark - RawData from/to NSData

NSData *toNSData(const engine::RawData &data)
{
  return [[NSData alloc] initWithBytes:data.getData() length:data.getLength()];
}

engine::RawData fromNSData(NSData *const data)
{
  return engine::RawData(folly::IOBuf::copyBuffer(data.bytes, data.length));
}
} // namespace diamond
