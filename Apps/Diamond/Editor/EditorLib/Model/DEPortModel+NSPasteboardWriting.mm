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

#import "DEPortModel+NSPasteboardWriting.h"

#import <Model/DEModelWireModel.h>

#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wswitch-default"

#import <Engine/serialization/flatbuffers_serializer.h>
#import <diamond/foundation/flatbuffers_verifier.h>

#pragma clang diagnostic pop

NS_ASSUME_NONNULL_BEGIN

NSData *DESerializeForPasteboard(DEPortModel *port)
{
  dflatbuffers::FlatBufferBuilder builder;
  auto enginePort = diamond::wirePortFromPortModel(port);
  builder.Finish(pack(builder, enginePort));

  NSMutableData *outbuf = [NSMutableData dataWithLength:builder.GetSize()];
  memcpy(outbuf.mutableBytes, builder.GetBufferPointer(), builder.GetSize());
  return outbuf;
}

DEPortModel *_Nullable DEPortModelFromPasteboardData(NSData *data)
{
  diamond::engine::Port output;
  auto verifier = dflatbuffers::OrigamiVerifier((const uint8_t *)data.bytes, data.length);
  if (verifier.VerifyBuffer<diamond::engine::PortF>(nullptr)) {
    output = unpack(dflatbuffers::GetRoot<diamond::engine::PortF>((char *)data.bytes));
    return diamond::portModelFromWirePort(output);
  } else {
    return nil;
  }
}

NS_ASSUME_NONNULL_END
