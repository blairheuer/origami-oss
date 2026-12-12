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

#import "HTTPClass.h"

#import <EngineTypeAdapter/objc_collections_interop.h>
#import <EngineTypeAdapter/objc_interop.h>
#import <EngineTypeAdapter/unstructuredToObjc.h>
#import <Utils/DNetworkUtils.h>
#import <Utils/NSURL+DEString.h>
#import <diamond/jscore/jsi_engine_interop.h>
#import <diamond/network/NetworkUtils.h>

#import "HostTypes.h"

using namespace facebook::jsi;
using namespace facebook::hermes;

namespace diamond::editor::scripting {
#pragma mark - HTTP Request

static DEResourceType _resourceTypeFromExtension(const std::string &ext)
{
  if (ext == "wav" || ext == "aiff" || ext == "mp3" || ext == "m4a") {
    return DEResourceTypeSound;
  } else if (ext == "m4v" || ext == "mov") {
    return DEResourceTypeVideo;
  } else if (ext == "png" || ext == "jpg" || ext == "jpeg" || ext == "gif" || ext == "webp" || ext == "hdr" ||
             ext == "exr" || ext == "tiff") {
    return DEResourceTypeImage;
  } else if (ext == "js") {
    return DEResourceTypeScript;
  } else if (ext == "txt" || ext == "json") {
    return DEResourceTypeDataFile;
  } else if (ext == "lottie" || ext == "jlottie") {
    return DEResourceTypeLottieAnimation;
  } else {
    return DEResourceTypeUnknown;
  }
}

Function HTTPRequest::runFn(facebook::jsi::Runtime &rt)
{
  return Function::createFromHostFunction(
    rt, PropNameID::forAscii(rt, "run"), 0, [this](Runtime &rt, const Value &thisVal, const Value *args, size_t count) {
      if (auto strongHttpObject = this->weakHttpObject_.lock()) {
        strongHttpObject->run(this->taskId_);
      } else {
        throw JSINativeException("Missing HTTP Object");
      }

      return Value::undefined();
    });
}

Function HTTPRequest::cancelFn(facebook::jsi::Runtime &rt)
{
  return Function::createFromHostFunction(rt,
                                          PropNameID::forAscii(rt, "cancel"),
                                          0,
                                          [this](Runtime &rt, const Value &thisVal, const Value *args, size_t count) {
                                            if (auto strongHttpObject = this->weakHttpObject_.lock()) {
                                              strongHttpObject->cancel(this->taskId_);
                                            } else {
                                              throw JSINativeException("Missing HTTP Object");
                                            }

                                            return Value::undefined();
                                          });
}

Value HTTPRequest::get(Runtime &rt, const PropNameID &propName)
{
  auto name = propName.utf8(rt);
  if (name == "run") {
    return runFn(rt);
  } else if (name == "cancel") {
    return cancelFn(rt);
  } else {
    throw JSError(rt, "Unknown property:" + name);
  }
}

#pragma mark - HTTP Class

bool HTTPClass::hasPendingTasks() const
{
  __block bool hasPendingTasks = false;
  [tasks_ enumerateObjects:^(DEIdentifier identifier, NSURLSessionDataTask *_Nonnull object, BOOL *_Nonnull stop) {
    if (object.state == NSURLSessionTaskStateRunning) {
      hasPendingTasks = true;
      *stop = YES;
    }
  }];
  return hasPendingTasks;
}

void HTTPClass::cancelAllPendingTasks()
{
  [tasks_ enumerateObjects:^(DEIdentifier identifier, NSURLSessionDataTask *_Nonnull object, BOOL *_Nonnull stop) {
    cancel(identifier);
  }];
}

void HTTPClass::run(const DIdentifier taskId)
{
  NSURLSessionDataTask *task = tasks_[taskId];
  if (!task) {
    return;
  }
  if (task.state != NSURLSessionTaskStateRunning) {
    [task resume];
  }
}

void HTTPClass::cancel(const DIdentifier taskId)
{
  NSURLSessionDataTask *task = tasks_[taskId];
  if (!task) {
    return;
  }
  [task cancel];
}

Function HTTPClass::requestFn(Runtime &runtime)
{
  return Function::createFromHostFunction(
    runtime,
    PropNameID::forAscii(runtime, "request"),
    2,
    [this](Runtime &rt, const Value &thisVal, const Value *args, size_t count) {
      if (count < 2) {
        throw JSError(rt, "request requires at least 2 parameters. (URL and callback)");
      }

      auto url = args[0].getString(rt).utf8(rt);

      if (!args[1].isObject()) {
        throw JSError(rt, "request first parameter must be a callback or options");
      }

      if (count >= 3 && !args[2].isObject()) {
        throw JSError(rt, "request second parameter must be a callback");
      }

      auto firstParam = args[1].getObject(rt);

      NSString *urlString = diamond::toNSString(url);
      if (!urlString || urlString.length == 0) {
        throw JSError(rt, "URL parameter shouldn't be empty");
      }

      NSURL *requestURL = DEURLFromStringEncodingInvalidCharacters(urlString);
      if (!requestURL) {
        throw JSError(rt, "URL parameter is malformed, unable to generate URL.");
      }

      NSMutableURLRequest *request = [[NSMutableURLRequest alloc] initWithURL:requestURL];
      request.HTTPMethod = @"GET";
      NSMutableDictionary<NSString *, NSString *> *httpHeaders = [request.allHTTPHeaderFields mutableCopy];

      std::shared_ptr<Object> userCallbackRef = nullptr;
      if (firstParam.isFunction(rt)) {
        userCallbackRef = std::make_shared<Object>(args[1].getObject(rt));
      } else {
        auto configObject = std::move(firstParam);
        if (configObject.hasProperty(rt, "method")) {
          request.HTTPMethod = diamond::toNSString(configObject.getProperty(rt, "method").getString(rt).utf8(rt));
        }
        if (configObject.hasProperty(rt, "body")) {
          auto bodyUnstr = diamond::js::jsiValueToUnstructured(configObject.getProperty(rt, "body"), rt);
          id bodyAs = diamond::jsonFromUnstructured(bodyUnstr);

          NSString *bodyString = diamond::network::stringValueForParameter(bodyAs);
          if (bodyString.length > 0) {
            NSData *bodyData = [bodyString dataUsingEncoding:NSUTF8StringEncoding];
            if (bodyData) {
              request.HTTPBody = bodyData;
              httpHeaders[@"Content-Type"] = @"application/json";
            }
          }
        }
        if (configObject.hasProperty(rt, "headers")) {
          auto requestHeaders = diamond::js::jsiValueToUnstructured(configObject.getProperty(rt, "headers"), rt);
          if (requestHeaders.asMap() != diamond::engine::Unstructured::emptyMap()) {
            NSDictionary<NSString *, id> *headers = diamond::jsonFromUnstructured(requestHeaders);
            [headers
              enumerateKeysAndObjectsUsingBlock:^(NSString *_Nonnull key, id _Nonnull value, BOOL *_Nonnull stop) {
                httpHeaders[key] = diamond::network::stringValueForParameter(value);
              }];
          }
        }

        if (count < 3) {
          throw JSError(rt, "request missing callback parameter.");
        }
        userCallbackRef = std::make_shared<Object>(args[2].getObject(rt));
      }

      // Finalize headers
      request.allHTTPHeaderFields = [httpHeaders copy];
      request.cachePolicy = NSURLRequestUseProtocolCachePolicy;

      NSURLSession *session = [NSURLSession sessionWithConfiguration:NSURLSessionConfiguration.defaultSessionConfiguration];
      const auto taskId = DIdentifierCreate();

      NSURLSessionDataTask *dataTask = [session
        dataTaskWithRequest:request
          completionHandler:^(
            NSData *_Nullable data, NSURLResponse *_Nullable response, NSError *_Nullable requestError) {
            // Pass all to the callback.
            dispatch_async(dispatch_get_main_queue(), ^{
              // Grab the response headers.
              std::string contentType;
              diamond::engine::Unstructured responseUnstr = diamond::engine::Unstructured::emptyMap();
              if ([response respondsToSelector:@selector(allHeaderFields)]) {
                NSDictionary<NSString *, id> *headers = [(NSHTTPURLResponse *)response allHeaderFields];
                responseUnstr = diamond::engine::unstructuredFromObject(headers);
                const auto &headerMap = responseUnstr.asMap();
                const auto &contentIt = headerMap.find("Content-Type");
                if (contentIt != headerMap.end()) {
                  contentType = contentIt->second.asString();
                }
              }

              auto ext = diamond::network::fileExtensionForContentType(contentType);
              if (ext.empty()) {
                ext = "unknown";
              }
              auto resourceType = _resourceTypeFromExtension(ext);
              NSString *strContent;
              if (resourceType == DEResourceTypeUnknown || resourceType == DEResourceTypeDataFile) {
                strContent = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
              }

              std::string err;
              auto responseJSI = diamond::js::engineValueToJSIValue(
                diamond::engine::Value(responseUnstr), diamond::engine::Type::UNSTRUCTURED, rt, NULL, err);

              // Grab the error, if any.
              auto errValue = requestError ? String::createFromUtf8(rt, diamond::fromNSString(requestError.description))
                                           : Value::null();

              Value contentValue = Value::null();
              if (strContent) {
                contentValue = String::createFromUtf8(rt, diamond::fromNSString(strContent));
              } else {
                std::string fileName = std::to_string(DIdentifierCreate()) + "." + ext;
                std::shared_ptr<Resource> resource =
                  std::make_shared<Resource>(data, toNSString(fileName), resourceType);
                contentValue = Object::createFromHostObject(rt, resource);
              }

              // TODO: Avoid accessing rt ref inside a block.
              userCallbackRef->asFunction(rt).call(rt, contentValue, responseJSI, errValue);
            });
          }];

      [this->tasks_ setObject:dataTask forIdentifier:taskId];
      auto httpRequestObj = std::make_shared<HTTPRequest>(taskId, this->getWeak());
      return Object::createFromHostObject(rt, httpRequestObj);
    });
}

void HTTPClass::installOnRuntime(facebook::jsi::Runtime &runtime)
{
  auto HTTPObject = Object(runtime);
  HTTPObject.setProperty(runtime, "request", requestFn(runtime));
  runtime.global().setProperty(runtime, "HTTP", HTTPObject);
}
} // namespace diamond::editor::scripting
