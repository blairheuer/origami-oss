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

#include <memory>
#include <vector>

#import <Foundation/Foundation.h>

#import <Model/DIdentifierMutableDictionary.h>
#include <diamond/core/didentifier.h>
#include <hermes/hermes.h>

namespace diamond::editor::scripting {
class HTTPRequest;

#pragma mark - HTTP

/// Class that provides HTTP Networking for JS Scripting.
///
/// The methods available on the JS side are:
// clang-format off
  ///
  /// @function request(url, options, callback)
  /// Creates an HTTP request to fetch either text, json or some specific asset like image or audio file.
  /// @arg {json} options. Optional parameters that change the behavior of the HTTP request. The available properties are:
  /// method: The request can be GET, PUT, POST, etc.
  /// body: A JSON object for the body to include with the request.
  /// header:  A JSON object for the header to include with the request.
  /// content-type: a string containing the expected type that needs to be decoded from the response (text/plain, application/json, image/png)
  /// @arg callback. This method would be called when the network call is finished.
  /// There are three arguments on the callback:
  /// content: the actual text or resource object from the response, it can be null if an error happened.
  /// response: a json containing the response object such as the HTTP code, headers, etc.
  /// error: a text explaining the reason for the failed HTTP response or null.
  /// @returns an HTTPRequest object
  /// @example
  /// HTTP.request(url,  (content, response, err) => {
  ///   console.log('content:' + content);
  /// }).run();
  ///
// clang-format on
class HTTPClass final : public std::enable_shared_from_this<HTTPClass> {
public:
  HTTPClass()
    : tasks_([DIdentifierMutableDictionary new])
  {
  }

  ~HTTPClass()
  {
    cancelAllPendingTasks();
  }

  /// Needs to call this method before starting to execute scripts to hook HTTP methods to this object.
  void installOnRuntime(facebook::jsi::Runtime &rt);

  /// Needed to check if there's a timer currently running.
  bool hasPendingTasks() const;

  /// End all pending timers.
  void cancelAllPendingTasks();

private:
  facebook::jsi::Function requestFn(facebook::jsi::Runtime &);
  void run(const DIdentifier);
  void cancel(const DIdentifier);
  std::weak_ptr<HTTPClass> getWeak()
  {
    return weak_from_this();
  }

  DIdentifierMutableDictionary<NSURLSessionDataTask *> *tasks_;
  friend class HTTPRequest;
};

#pragma mark - HTTPRequest

/// This is a HostObject class that represent and HTTPRequestObject created by HTTP.request(...)
/// the methods that are available on JS side are:
/// @function run()
/// Starts the HTTP Request.
///
/// @function cancel()
/// Stops an HTTP request that is currently running, otherwise this method has no effect.
///
class HTTPRequest : public facebook::jsi::HostObject {
public:
  explicit HTTPRequest(const DIdentifier taskId, std::weak_ptr<HTTPClass> httpObj)
    : taskId_(taskId)
    , weakHttpObject_(std::move(httpObj))
  {
  }

  ~HTTPRequest() override = default;

  facebook::jsi::Value get(facebook::jsi::Runtime &rt, const facebook::jsi::PropNameID &propName) override;

private:
  const DIdentifier taskId_;
  const std::weak_ptr<HTTPClass> weakHttpObject_;

  facebook::jsi::Function runFn(facebook::jsi::Runtime &);
  facebook::jsi::Function cancelFn(facebook::jsi::Runtime &);
};
} // namespace diamond::editor::scripting
