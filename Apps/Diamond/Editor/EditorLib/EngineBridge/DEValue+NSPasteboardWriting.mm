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

#import <Model/DETypeInfo+Factories.h>
#import <Model/DEValue+WireDefs.h>

#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wswitch-default"

#import <diamond/foundation/flatbuffers_verifier.h>
#import <diamond/foundation/value_generated.h>
#import <diamond/foundation/wire_editor_generated.h>

#pragma clang diagnostic pop

@implementation DEValue (Serialization)

+ (instancetype)valueFromPasteboardData:(NSData *)data
{
  diamond::engine::Value output;
  auto verifier = dflatbuffers::OrigamiVerifier((const uint8_t *)data.bytes, data.length);
  if (diamond::engine::VerifyValueFBuffer(verifier)) {
    output = unpack(dflatbuffers::GetRoot<diamond::engine::ValueF>((char *)data.bytes));
    return [DEValue valueWithWireValue:output];
  } else {
    return nil;
  }
}

- (NSData *)serializedForPasteboard
{
  diamond::engine::Value value = self.wireValue;
  dflatbuffers::FlatBufferBuilder builder;
  builder.Finish(pack(builder, value));
  NSMutableData *outbuf = [NSMutableData dataWithLength:builder.GetSize()];
  memcpy(outbuf.mutableBytes, builder.GetBufferPointer(), builder.GetSize());
  return outbuf;
}

#pragma mark - NSCoding

- (instancetype)initWithCoder:(NSCoder *)aDecoder
{
  DEValue *value = [DEValue valueFromPasteboardData:[aDecoder decodeDataObject]];
  DEValueType type = (DEValueType)[aDecoder decodeIntForKey:@"type"];
  DEValueSubtype subtype;
  subtype.raw = [aDecoder decodeIntForKey:@"subtype"];
  value = [value valueWithTypeInfo:[DETypeInfo typeInfoWithType:type subtype:subtype]];
  return value;
}

- (void)encodeWithCoder:(NSCoder *)coder
{
  [coder encodeDataObject:[self serializedForPasteboard]];
  [coder encodeInt:(NSUInteger)self.type forKey:@"type"];
  [coder encodeInt:self.subtype.raw forKey:@"subtype"];
}

@end
