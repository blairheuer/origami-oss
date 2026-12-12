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

#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/type_classes.h>
#include <diamond/network/NetworkUtils.h>
#include "prototype.h"

namespace diamond::engine {
class NetworkRequestPatch final
    : public PatchMultiPrototype<NetworkRequestPatch> {
 public:
  SUPPORTS_TYPE_VARIANCE(is_network);

  enum Ports : PortTag {
    URL = 1001,
    PerformRequest = 1002,
    URLParameters = 1003,
    Body = 1004,
    Method = 1005,
    RequestHeaders = 1006,
    DisableTimeout = 1007,
    ContentType = 1008,
    ExpectGraphQLStreamResponse =
        1009, // bool to know if the graphQL response is meant to be streamed

    Loading = 1011,
    Result = 1012,
    HasError = 1013,
    Error = 1014,
    ResponseHeaders = 1015,
  };

  PATCH_PROTOTYPE_USES_STATE;

  template <enum Type T, Subtype S = 0>
  void evaluateType(IPatchEvaluationContext& ctx) const;

  template <enum Type T, Subtype S = 0>
  if_supported<T, S> prototypeByType() const {
    TypeInfo typeInfo{T, S};
    Value defaultValue = Value::defaultValue(T);

    return Patch{
        .builtin = Builtin::NETWORK_REQUEST,
        .name = "Network Request",
        .inputs =
            {
                Port{
                    .name = "URL",
                    .tag = Ports::URL,
                    .typeInfo = {Type::STRING},
                    .defaultValue = "",
                },
                Port{
                    .name = "URL Parameters",
                    .tag = Ports::URLParameters,
                    .typeInfo = {Type::UNSTRUCTURED},
                    .defaultValue = Unstructured(Unstructured::Map()),
                },
                Port{
                    .name = "Body",
                    .tag = Ports::Body,
                    .typeInfo = {Type::UNSTRUCTURED},
                    .defaultValue = Unstructured(Unstructured::Map()),
                },
                Port{
                    .name = "Headers",
                    .tag = Ports::RequestHeaders,
                    .typeInfo = {Type::UNSTRUCTURED},
                    .defaultValue = Unstructured(Unstructured::Map()),
                },
                Port{
                    .name = "Method",
                    .tag = Ports::Method,
                    .typeInfo = {Type::INTEGER, SubtypeInteger::Enum},
                    .defaultValue = static_cast<Integer>(
                        diamond::network::HTTPRequestMethod::GET),
                    .editorData =
                        PortEditorData{
                            .enumOptions =
                                diamond::network::HTTPRequestMethodNames(),
                        }},
                Port{
                    .name = "Content Type",
                    .tag = Ports::ContentType,
                    .typeInfo = {Type::INTEGER, SubtypeInteger::Enum},
                    .defaultValue = static_cast<Integer>(
                        diamond::network::HTTPRequestContentType::AUTO),
                    .editorData =
                        PortEditorData{
                            .enumOptions =
                                diamond::network::HTTPRequestContentTypeNames(),
                        }},
                Port{
                    .name = "Disable Timeout",
                    .tag = Ports::DisableTimeout,
                    .typeInfo = {Type::BOOLEAN},
                    .defaultValue = false,
                },

                Port{
                    .name = "Expect GraphQL Stream",
                    .tag = Ports::ExpectGraphQLStreamResponse,
                    .typeInfo = {Type::BOOLEAN},
                    .defaultValue = false,
                    .editorData =
                        PortEditorData{
                            .hidden = true,
                            .hiddenValue = true,
                        }},
                Port{
                    .name = "Request",
                    .tag = Ports::PerformRequest,
                    .typeInfo = {Type::BOOLEAN, SubtypeBool::Pulse},
                    .defaultValue = false,
                },
                // TODO(14806901) We only look at input ports for variance so
                // add a fake/hidden port here
                Port{
                    .tag = UINT64_MAX,
                    .typeInfo = typeInfo,
                    .defaultValue = defaultValue,
                    .editorData =
                        PortEditorData{
                            .hidden = true,
                            .hiddenValue = true,
                            .isVariant = true,
                        }},
            },
        .outputs =
            {
                Port{
                    .name = "Loading",
                    .tag = Ports::Loading,
                    .typeInfo = {Type::BOOLEAN},
                    .defaultValue = false,
                },
                Port{
                    .name = "Result",
                    .tag = Ports::Result,
                    .typeInfo = typeInfo,
                    .defaultValue = defaultValue,
                },
                Port{
                    .name = "Error",
                    .tag = Ports::HasError,
                    .typeInfo = {Type::BOOLEAN},
                    .defaultValue = false,
                },
                Port{
                    .name = "Error",
                    .tag = Ports::Error,
                    .typeInfo = {Type::UNSTRUCTURED},
                    .defaultValue = Unstructured::empty(),
                },
                Port{
                    .name = "Headers",
                    .tag = Ports::ResponseHeaders,
                    .typeInfo = {Type::UNSTRUCTURED},
                    .defaultValue = Unstructured(Unstructured::Map()),
                },
            },
        .editorData =
            PatchEditorData{
                .libraryInfo =
                    {
                        .category = kEditorDataLibraryInfoCategoryData,
                        .isDefaultVariant = (T == Type::UNSTRUCTURED),
                    },
            },
    };
  }

  template <enum Type T, Subtype S = 0>
  not_supported<T, S> prototypeByType() const {
    return std::nullopt;
  };
};
} // namespace diamond::engine
